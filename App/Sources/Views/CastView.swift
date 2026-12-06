import SwiftUI
import Combine
import LifaCore
import QiguaCore

struct CastView: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme
    @Namespace private var modeNS
    @State private var now = Date()
    @State private var breathe = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    /// 摇卦模式下，第一爻落下之时即定格
    private var shownInstant: Date {
        state.mode == .coins ? (state.castMoment ?? now) : now
    }

    private var moment: LifaMoment? {
        Lifa.moment(at: shownInstant, timeZone: Lifa.standardTime)
    }

    /// 落定后滚到哪一段。默认是解读开头；调试时可用 `-scrollto reading.ziwei` 之类
    /// 直接停在命卦相参卡或 AI 解读卡上，便于自动化截图核对。
    private var debugLandingAnchor: String {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-scrollto"), i + 1 < args.count { return args[i + 1] }
        #endif
        return "reading"
    }

    var body: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        header
                        modePicker
                        momentCard
                        questionField
                        categoryRow

                        // 轮盘只在落卦那一刻出现：月 → 日 → 时 逐宫落定，落定后退场
                        if state.casting {
                            PalaceRing(
                                palaces: Xiaoliuren.palaces(for: state.ruleset),
                                highlight: state.ringHighlight < 0 ? 0 : state.ringHighlight,
                                coreTitle: state.ringHighlight < 0 ? "—" : state.palace(state.ringHighlight).name,
                                corePhase: state.ringPhase,
                                coreColor: state.ringHighlight < 0 ? Ink.secondaryText(scheme) : Ink.palaceColor(state.ringHighlight),
                                diameter: 268
                            )
                            .frame(maxWidth: .infinity)
                            .id("ring")
                            .transition(.scale(scale: 0.86).combined(with: .opacity))
                        } else if state.mode == .time {
                            quietMark
                        } else {
                            CoinBoard()
                                .transition(.opacity)
                        }

                        Text(hintText)
                            .font(.system(size: 12))
                            .lineSpacing(3)
                            .foregroundStyle(Ink.secondaryText(scheme))
                            .frame(maxWidth: .infinity, alignment: .center)
                            .multilineTextAlignment(.center)

                        if let blocked = state.blockMessage {
                            Text(blocked)
                                .font(.system(size: 12))
                                .lineSpacing(3)
                                .foregroundStyle(Ink.cinnabar)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                                .padding(.horizontal, 8)
                                .transition(.opacity)
                        }

                        if state.mode == .time {
                            castButton
                        }

                        if let reading = state.current {
                            ReadingView(reading: reading)
                                .id("reading")
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 4)
                    .padding(.bottom, 56)
                    .frame(minHeight: geo.size.height, alignment: .top)
                    .animation(.spring(response: 0.42, dampingFraction: 0.82), value: state.casting)
                    .animation(.spring(response: 0.34, dampingFraction: 0.86), value: state.mode)
                }
                .scrollIndicators(.hidden)
                .onChange(of: state.casting) { _, casting in
                    if casting {
                        // 起课瞬间把轮盘带到视线中央
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                            proxy.scrollTo("ring", anchor: .center)
                        }
                    } else if state.current != nil {
                        // 落定后把结果带进视野
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                            proxy.scrollTo(debugLandingAnchor, anchor: .top)
                        }
                        // 卡内的锚点要等解读区布局完成才找得到，补一次
                        if debugLandingAnchor != "reading" {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                                    proxy.scrollTo(debugLandingAnchor, anchor: .top)
                                }
                            }
                        }
                    }
                }
                .onChange(of: state.readingVersion) { _, _ in
                    // 被拦下但已有旧课时，同样把结果带进来
                    if !state.casting, state.current != nil {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                            proxy.scrollTo(debugLandingAnchor, anchor: .top)
                        }
                    }
                }
                .onAppear {
                    #if DEBUG
                    // 调试用：带 -autocast 启动时自动起一课，便于自动化截图核对界面
                    if ProcessInfo.processInfo.arguments.contains("-autocast"), state.current == nil {
                        state.cast()
                    }
                    #endif
                }
            }
        }
        .onReceive(timer) { tick in
            // 摇卦一旦定格，就不必再逐秒刷新
            if state.mode == .time || state.castMoment == nil { now = tick }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(state.mode == .time ? "此刻起课" : "手动摇卦")
                .contentTransition(.interpolate)
                .font(.serif(30, weight: .bold))
                .foregroundStyle(Ink.text(scheme))
            Text("以小六壬为体，参以梅花、纳甲")
                .font(.system(size: 13))
                .foregroundStyle(Ink.secondaryText(scheme))
        }
        .padding(.top, 4)
    }

    /// 起卦方式：时刻起课 / 手动摇卦
    private var modePicker: some View {
        HStack(spacing: 0) {
            ForEach(CastMethod.allCases, id: \.self) { m in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                        state.setMode(m)
                    }
                } label: {
                    Text(m.name)
                        .font(.system(size: 13.5, weight: state.mode == m ? .semibold : .regular))
                        .foregroundStyle(state.mode == m ? Ink.text(scheme) : Ink.secondaryText(scheme))
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background {
                            if state.mode == m {
                                Capsule(style: .continuous)
                                    .fill(.white.opacity(scheme == .dark ? 0.14 : 0.92))
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                                    .matchedGeometryEffect(id: "mode", in: modeNS)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .glassSurface()
        .accessibilityIdentifier("cast.mode")
    }

    private var hintText: String {
        if state.casting { return "落宫中…" }
        return state.mode == .time
            ? "以按下那一刻为准，时间不可挑选、不可重摇。"
            : "自初爻起摇满六爻即落卦；起卦之时按第一爻定格。"
    }

    /// 起课前的静心提示：起课本就要先静下来默念所问之事
    private var quietMark: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Ink.cinnabar.opacity(0.16), .clear],
                                         center: .center, startRadius: 2, endRadius: 44))
                    .frame(width: 88, height: 88)
                Circle()
                    .strokeBorder(Ink.cinnabar.opacity(0.28), lineWidth: 1)
                    .frame(width: 48, height: 48)
                Circle()
                    .fill(Ink.cinnabar.opacity(0.55))
                    .frame(width: 6, height: 6)
            }
            .scaleEffect(breathe ? 1.08 : 0.92)
            .animation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true), value: breathe)

            Text("静心，默念所问之事")
                .font(.serif(15))
                .foregroundStyle(Ink.secondaryText(scheme))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .onAppear { breathe = true }
        .transition(.opacity)
    }

    private var momentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(shownInstant, format: .dateTime.hour().minute())
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Ink.text(scheme))
                Text(shownInstant, format: .dateTime.second())
                    .font(.system(size: 15))
                    .foregroundStyle(Ink.secondaryText(scheme))
                    .monospacedDigit()
                Spacer()
                if state.mode == .coins && state.castMoment != nil {
                    Circle().fill(Ink.cinnabar).frame(width: 6, height: 6)
                    Text("起卦之时").font(.system(size: 11)).foregroundStyle(Ink.secondaryText(scheme))
                } else {
                    Circle().fill(Ink.good).frame(width: 6, height: 6)
                    Text("实时").font(.system(size: 11)).foregroundStyle(Ink.secondaryText(scheme))
                }
            }

            if let m = moment {
                let cols = [GridItem(.flexible()), GridItem(.flexible())]
                LazyVGrid(columns: cols, spacing: 8) {
                    cell("公历", "\(m.civilYear)年\(m.civilMonth)月\(m.civilDay)日")
                    cell("农历", "\(m.lunar.year)年\(m.lunar.monthName)\(m.lunar.dayName)")
                    cell("时辰", "\(m.hourBranchName)时")
                    cell("四柱", m.pillars.description)
                }
            }
        }
        .padding(16)
        .glassSurface()
    }

    private func cell(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label).font(.system(size: 10)).foregroundStyle(Ink.secondaryText(scheme))
            Text(value).font(.system(size: 14, weight: .medium)).foregroundStyle(Ink.text(scheme))
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(.white.opacity(scheme == .dark ? 0.05 : 0.45), in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
    }

    private var questionField: some View {
        @Bindable var state = state
        return HStack(spacing: 8) {
            Image(systemName: "text.bubble")
                .font(.system(size: 14))
                .foregroundStyle(Ink.secondaryText(scheme))
            TextField("具体想问什么？例如：这份工作还要不要继续等", text: $state.question)
                .font(.system(size: 14))
                .textInputAutocapitalization(.never)
                .onChange(of: state.question) { _, new in
                    if let k = detect(new) { state.category = k }
                }
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .glassSurface()
    }

    private func detect(_ text: String) -> QuestionCategory? {
        let map: [(String, QuestionCategory)] = [
            ("钱", .wealth), ("财", .wealth), ("生意", .wealth), ("投资", .wealth), ("工资", .wealth),
            ("工作", .career), ("事业", .career), ("面试", .career), ("老板", .career), ("项目", .career),
            ("感情", .love), ("喜欢", .love), ("对象", .love), ("结婚", .love), ("分手", .love), ("复合", .love),
            ("身体", .health), ("健康", .health), ("病", .health), ("医院", .health), ("检查", .health),
            ("出行", .travel), ("搬家", .travel), ("出国", .travel), ("签证", .travel), ("出差", .travel),
            ("考试", .study), ("读书", .study), ("论文", .study), ("证书", .study), ("录取", .study),
            ("丢", .lost), ("找不", .lost), ("不见", .lost), ("寻物", .lost)
        ]
        for (key, cat) in map where text.contains(key) { return cat }
        return nil
    }

    private var categoryRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(QuestionCategory.allCases, id: \.self) { c in
                    Button {
                        state.category = c
                    } label: {
                        Text(c.name)
                            .font(.system(size: 13, weight: state.category == c ? .semibold : .regular))
                            .foregroundStyle(state.category == c ? .white : Ink.secondaryText(scheme))
                            .padding(.horizontal, 14)
                            .frame(height: 32)
                            .background {
                                if state.category == c {
                                    Capsule().fill(Ink.cinnabar)
                                } else {
                                    Capsule().fill(.white.opacity(scheme == .dark ? 0.06 : 0.5))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var castButton: some View {
        let cooling = state.cooldownRemaining > 0
        return Button {
            state.cast()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: cooling ? "hourglass" : "sparkles")
                Text(state.casting ? "起课中…"
                     : (cooling ? "请等 \(state.cooldownRemaining) 秒"
                        : (state.current == nil ? "起课" : "再起一课")))
                    .font(.system(size: 17, weight: .semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                LinearGradient(colors: cooling
                               ? [Ink.cinnabar.opacity(0.45), Ink.cinnabar.opacity(0.32)]
                               : [Ink.cinnabar, Ink.cinnabar.opacity(0.78)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: Capsule(style: .continuous)
            )
            .shadow(color: Ink.cinnabar.opacity(cooling ? 0.12 : 0.35), radius: 16, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(state.casting || cooling)
        .animation(.easeInOut(duration: 0.25), value: cooling)
        .accessibilityIdentifier("cast.cast")
    }
}
