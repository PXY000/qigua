import SwiftUI
import QiguaCore
import LifaCore

struct ReadingView: View {
    let reading: QiguaReading
    /// 这一课所问的原话。卦例里回看时传当时记下的；起课页留空就用当前输入。
    var question: String?
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme
    @State private var detailTab = 0

    /// AI 解读（结合命盘）
    @State private var aiText: String?
    @State private var aiBusy = false
    @State private var aiError: String?
    /// 这段文案是谁写的（「服务商 · 模型」），缓存回读时标得住出处
    @State private var aiLabel: String?

    /// 这一课到底在问什么
    private var asked: String { question ?? state.question }

    /// 发给模型的事实包 —— 同时也是本地缓存的键
    private var factPack: String {
        QiguaFactPack.text(reading: reading, question: asked,
                           natal: state.natal, insight: insight,
                           anchor: anchor)
    }

    /// 这一课配上的命盘相参
    private var insight: ZiweiInsight? {
        guard let natal = state.natal else { return nil }
        return ZiweiInsight.make(reading: reading, natal: natal)
    }

    /// 这一课的应期锚（卦的时间坐标对到命盘的大限与流年）
    private var anchor: TimingAnchor {
        TimingAnchor.make(reading: reading, natal: state.natal)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            conclusionCard
            evidenceCard
            if let insight {
                ziweiCard(insight)
            }
            timingCard(anchor)
            narrativeCard
            aiCard
        }
        .onAppear {
            restoreCachedReading()
            #if DEBUG
            // 调试用：-detailtab N 直接切到指定的依据页
            let args = ProcessInfo.processInfo.arguments
            if let i = args.firstIndex(of: "-detailtab"), i + 1 < args.count, let t = Int(args[i + 1]) {
                detailTab = t
            }
            // -autogenerate：起课后自动点一次「生成解读」，便于核对整条请求链路
            if args.contains("-autogenerate"), aiText == nil, !aiBusy {
                generate()
            }
            #endif
        }
    }

    // MARK: 结论

    private var conclusionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                Text(reading.fusion.verdict)
                    .font(.serif(44, weight: .semibold))
                    .foregroundStyle(Ink.verdictColor(reading.fusion.verdict))
                VStack(alignment: .leading, spacing: 4) {
                    Text("时宫 · \(reading.xiaoliuren.hour.name) · \(reading.xiaoliuren.hour.wuXing)")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(Ink.text(scheme))
                    Text(hourSubtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Ink.secondaryText(scheme))
                }
                Spacer(minLength: 0)
                methodChip
            }

            // 天 · 地 · 人 三宫
            HStack(spacing: 6) {
                gongCell("月宫 · 天", "缘起", reading.xiaoliuren.monthIndex)
                Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.tertiary)
                gongCell("日宫 · 地", "事体", reading.xiaoliuren.dayIndex)
                Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(.tertiary)
                gongCell("时宫 · 人", "结果", reading.xiaoliuren.hourIndex)
            }

            // 势 / 变 / 细
            HStack(spacing: 8) {
                layerBox("势 · 小六壬", reading.fusion.shi, "时宫\(reading.xiaoliuren.hour.name)")
                layerBox("变 · 梅花", reading.fusion.bian, "体\(reading.meihua.ti)用\(reading.meihua.yong)")
                layerBox("细 · 纳甲", reading.fusion.xi,
                         reading.yongShen.isKong ? "用神逢空" : "临\(reading.yongShen.liuShen)")
            }

            // 卦象：本卦 → 变卦，动了几爻
            VStack(alignment: .leading, spacing: 4) {
                Text(reading.fusion.guaNote)
                    .font(.serif(13.5))
                    .foregroundStyle(Ink.text(scheme))
                if let pattern = reading.fusion.patternNote {
                    Text(pattern)
                        .font(.system(size: 11.5))
                        .lineSpacing(3)
                        .foregroundStyle(Ink.secondaryText(scheme))
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Ink.cinnabar.opacity(0.06), in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))

            Text("三法分工：势定方向，变定过程，细定条件。判语以势为主、以变与细修正，不取平均；三法同向时才下重话。")
                .font(.system(size: 11.5))
                .foregroundStyle(Ink.secondaryText(scheme))
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.white.opacity(scheme == .dark ? 0.05 : 0.45),
                            in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))

            Text(reading.fusion.headline)
                .font(.serif(15))
                .foregroundStyle(Ink.text(scheme))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
        .accessibilityIdentifier("reading.conclusion")
    }

    /// 这一课是怎么起的
    private var methodChip: some View {
        HStack(spacing: 4) {
            Image(systemName: reading.method == .coins ? "hand.tap" : "clock")
                .font(.system(size: 10, weight: .medium))
            Text(reading.method.name)
                .font(.system(size: 10.5, weight: .medium))
        }
        .foregroundStyle(reading.method == .coins ? Ink.cinnabar : Ink.secondaryText(scheme))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background((reading.method == .coins ? Ink.cinnabar : Ink.secondaryText(scheme)).opacity(0.12),
                    in: Capsule())
    }

    private func gongCell(_ top: String, _ bottom: String, _ index: Int) -> some View {
        VStack(spacing: 4) {
            Text(top).font(.system(size: 9.5, weight: .semibold)).foregroundStyle(.secondary)
            Text(Xiaoliuren.palaces(for: reading.xiaoliuren.ruleset)[index].name)
                .font(.serif(19, weight: .semibold))
                .foregroundStyle(Ink.palaceColor(index))
            Text(bottom).font(.system(size: 10)).foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.white.opacity(scheme == .dark ? 0.05 : 0.45),
                    in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
    }

    /// 时宫副标题：只显示本派所传的字段
    private var hourSubtitle: String {
        let h = reading.xiaoliuren.hour
        var parts: [String] = []
        if !h.spirit.isEmpty { parts.append("临\(h.spirit)") }
        parts.append(h.direction)
        if !h.numbers.isEmpty { parts.append("数\(h.numbers)") }
        return parts.joined(separator: " · ")
    }

    private func layerBox(_ title: String, _ value: String, _ note: String) -> some View {
        VStack(spacing: 3) {
            Text(title).font(.system(size: 10)).foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Ink.levelColor(value))
            Text(note).font(.system(size: 9.5)).foregroundStyle(.tertiary).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(.white.opacity(scheme == .dark ? 0.05 : 0.45),
                    in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
    }

    // MARK: 说人话

    private var narrativeCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("解 · 说人话", systemImage: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Ink.text(scheme))
                Spacer()
                Text("离线模板")
                    .font(.system(size: 10.5))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.white.opacity(scheme == .dark ? 0.08 : 0.6), in: Capsule())
                    .foregroundStyle(Ink.secondaryText(scheme))
            }

            ForEach(Narrative.sections(for: reading, anchor: anchor)) { section in
                VStack(alignment: .leading, spacing: 5) {
                    Text(section.title)
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1)
                        .foregroundStyle(Ink.cinnabar.opacity(0.85))
                    Text(section.body)
                        .font(.serif(14))
                        .lineSpacing(5)
                        .foregroundStyle(Ink.text(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }

    // MARK: 依据

    private var evidenceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("依据", selection: $detailTab) {
                Text("小六壬").tag(0)
                Text("梅花").tag(1)
                Text("纳甲").tag(2)
            }
            .pickerStyle(.segmented)

            switch detailTab {
            case 1: meihuaDetail
            case 2: najiaDetail
            default: xiaoliurenDetail
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }

    private var xiaoliurenDetail: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(reading.xiaoliuren.hour.verse)
                .font(.serif(14))
                .lineSpacing(5)
            row("方位", reading.xiaoliuren.hour.direction + " · 五行属" + reading.xiaoliuren.hour.wuXing)
            if !reading.xiaoliuren.hour.spirit.isEmpty {
                row("临宫神煞", reading.xiaoliuren.hour.spirit)
            }
            if !reading.xiaoliuren.hour.numbers.isEmpty {
                row("应数", reading.xiaoliuren.hour.numbers)
            }
            row("计数过程",
                "正月起大安，数至\(reading.moment.lunar.monthName)得\(reading.xiaoliuren.month.name)；"
                + "自\(reading.xiaoliuren.month.name)起初一，数至\(reading.moment.lunar.dayName)得\(reading.xiaoliuren.day.name)；"
                + "自\(reading.xiaoliuren.day.name)起子时，数至\(reading.moment.hourBranchName)时得\(reading.xiaoliuren.hour.name)")
        }
    }

    private var meihuaDetail: some View {
        VStack(alignment: .leading, spacing: 12) {
            if reading.method == .coins, reading.yaogua != nil {
                coinStrip
            }
            HStack(spacing: 16) {
                hexagram("本卦", reading.meihua.ben, moving: reading.meihua.movingLines)
                hexagram("互卦", reading.meihua.hu, moving: [])
                hexagram("变卦", reading.meihua.bian, moving: [])
                Spacer()
            }
            row("卦名", "「\(reading.meihua.ben.name)」之「\(reading.meihua.bian.name)」")
            row("动爻", movingText)
            row("体用", "体 \(reading.meihua.ti)（\(reading.meihua.tiWuXing)） · 用 \(reading.meihua.yong)（\(reading.meihua.yongWuXing)）")
            Text(reading.meihua.relation.text).font(.serif(14)).lineSpacing(5)

            if let text = HexagramTexts.text(for: reading.meihua.ben) {
                Divider().opacity(0.5).padding(.vertical, 2)
                VStack(alignment: .leading, spacing: 7) {
                    Text("本卦 · \(reading.meihua.ben.name)")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1)
                        .foregroundStyle(Ink.cinnabar.opacity(0.85))
                    classical("卦辞", text.judgment)
                    classical("象曰", text.image)
                    Text(text.gist)
                        .font(.serif(14))
                        .lineSpacing(5)
                        .foregroundStyle(Ink.text(scheme))
                }
            }

            if reading.meihua.bian.name != reading.meihua.ben.name,
               let bianText = HexagramTexts.text(for: reading.meihua.bian) {
                Divider().opacity(0.5).padding(.vertical, 2)
                VStack(alignment: .leading, spacing: 7) {
                    Text("之卦 · \(reading.meihua.bian.name)")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1)
                        .foregroundStyle(Ink.cinnabar.opacity(0.85))
                    classical("卦辞", bianText.judgment)
                    Text(bianText.gist)
                        .font(.serif(14))
                        .lineSpacing(5)
                        .foregroundStyle(Ink.text(scheme))
                }
            }
        }
    }

    /// 手摇六爻的三枚钱面记录，可以逐爻核对
    private var coinStrip: some View {
        HStack(spacing: 0) {
            ForEach(Array((reading.yaogua?.yaos ?? []).enumerated()), id: \.offset) { i, t in
                VStack(spacing: 3) {
                    Text(["初", "二", "三", "四", "五", "上"][i])
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                    Text(t.coinsSymbol)
                        .font(.system(size: 11))
                        .foregroundStyle(t.isMoving ? Ink.cinnabar : Ink.text(scheme))
                    Text(t.signName)
                        .font(.serif(11, weight: .medium))
                        .foregroundStyle(t.isMoving ? Ink.cinnabar : Ink.secondaryText(scheme))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 6)
        .background(.white.opacity(scheme == .dark ? 0.05 : 0.45),
                    in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
    }

    private var movingText: String {
        let lines = reading.meihua.movingLines
        if lines.isEmpty { return "六爻安静，无动爻" }
        let names = ["初", "二", "三", "四", "五", "上"]
        return lines.map { "\(names[$0 - 1])爻" }.joined(separator: "、") + "动"
    }

    /// 经文行：卦辞与象传
    private func classical(_ label: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .frame(width: 30, alignment: .leading)
            Text(text)
                .font(.serif(14))
                .lineSpacing(5)
                .foregroundStyle(Ink.text(scheme))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private func hexagram(_ label: String, _ gua: Hexagram, moving: [Int]) -> some View {
        VStack(spacing: 5) {
            Text(label).font(.system(size: 10.5)).foregroundStyle(.secondary)
            HexagramGlyph(lines: gua.lines, movingLines: moving, width: 54,
                          tint: Ink.cinnabar, ink: Ink.text(scheme).opacity(0.82))
        }
    }

    private var najiaDetail: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(spacing: 0) {
                HStack {
                    Text("六神").frame(width: 40, alignment: .leading)
                    Text("六亲").frame(width: 44, alignment: .leading)
                    Text("本卦").frame(maxWidth: .infinity, alignment: .leading)
                    Text("世应").frame(width: 40)
                    Text("变爻").frame(width: 56, alignment: .trailing)
                }
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.bottom, 6)

                ForEach((0..<6).reversed(), id: \.self) { i in
                    let line = reading.najia.lines[i]
                    HStack {
                        Text(line.liuShen).font(.system(size: 12)).foregroundStyle(.secondary)
                            .frame(width: 40, alignment: .leading)
                        Text(line.liuQin).font(.system(size: 12.5, weight: .medium))
                            .frame(width: 44, alignment: .leading)
                        Text("\(line.isYang ? "▅▅▅▅▅" : "▅▅ ▅▅") \(line.branchName)\(line.wuXing)")
                            .font(.serif(12.5))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        VStack(spacing: 2) {
                            if line.isShi { tag("世", Ink.cinnabar) }
                            if line.isYing { tag("应", Ink.indigo) }
                            if line.isKong { tag("空", Ink.bad) }
                            if line.isMoving { tag("动", Ink.good) }
                        }
                        .frame(width: 40)
                        Text(line.changedBranchName.map { "\($0)\(line.changedLiuQin ?? "")" } ?? "—")
                            .font(.serif(12))
                            .foregroundStyle(.secondary)
                            .frame(width: 56, alignment: .trailing)
                    }
                    .padding(.vertical, 7)
                    .background(line.isMoving ? Ink.cinnabar.opacity(0.08) : .clear)
                }
            }

            row("卦宫", "属\(reading.najia.palace)宫（\(reading.najia.palaceWuXing)），\(reading.najia.shiYao)爻持世，\(reading.najia.yingYao)爻为应")
            row("用神", "\(reading.category.name)取 \(reading.category.yongShen) · \(reading.yongShen.position)爻\(reading.yongShen.branchName)（\(reading.yongShen.wuXing)）临\(reading.yongShen.liuShen)")
            row("旬空", "\(GanZhi.branches[reading.moment.xunKong.0])\(GanZhi.branches[reading.moment.xunKong.1])\(reading.yongShen.isKong ? "（用神逢空）" : "（用神不空）")")
            Text(reading.category.hint).font(.serif(14))

            // 周易与纳甲的接点：动爻致变，辞随爻走
            if reading.yongShen.isMoving {
                Text("用神临动爻 —— 事正在变化之中。断事看变之后的去向，不可只看当下。")
                    .font(.serif(14))
                    .lineSpacing(5)
                    .foregroundStyle(Ink.cinnabar)
            }

            if let benText = HexagramTexts.text(for: reading.meihua.ben) {
                Divider().opacity(0.5).padding(.vertical, 2)
                VStack(alignment: .leading, spacing: 7) {
                    Text("卦辞")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1)
                        .foregroundStyle(Ink.cinnabar.opacity(0.85))
                    classical("本卦", "「\(reading.meihua.ben.name)」\(benText.judgment)")
                    if reading.meihua.bian.name != reading.meihua.ben.name,
                       let bianText = HexagramTexts.text(for: reading.meihua.bian) {
                        classical(movingText, "「\(reading.meihua.bian.name)」\(bianText.judgment)")
                    }
                }
            }
        }
    }

    private func tag(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 4).padding(.vertical, 1)
            .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 4))
    }

    private func row(_ key: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(key).font(.system(size: 12)).foregroundStyle(.secondary).frame(width: 58, alignment: .leading)
            Text(value).font(.system(size: 13)).foregroundStyle(Ink.text(scheme))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    // MARK: 命卦相参

    private func ziweiCard(_ insight: ZiweiInsight) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("命 · 结合你的命盘", systemImage: "circle.hexagongrid.circle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Ink.text(scheme))
                Spacer(minLength: 8)
                Text("虚岁 \(insight.xuSui) · \(insight.yearName)")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Ink.secondaryText(scheme))
            }

            Text(insight.headline)
                .font(.serif(17, weight: .semibold))
                .foregroundStyle(Ink.cinnabar)
                .fixedSize(horizontal: false, vertical: true)

            Text(insight.narrative)
                .font(.serif(13.5))
                .lineSpacing(5)
                .foregroundStyle(Ink.text(scheme))
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                ForEach(Array(insight.rows.enumerated()), id: \.offset) { pair in
                    HStack(alignment: .top, spacing: 10) {
                        Text(pair.element.label)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .frame(width: 34, alignment: .leading)
                        Text(pair.element.value)
                            .font(.system(size: 12))
                            .lineSpacing(3)
                            .foregroundStyle(Ink.text(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 6)
                    if pair.offset < insight.rows.count - 1 {
                        Divider().opacity(0.4)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 2)
            .background(.white.opacity(scheme == .dark ? 0.05 : 0.45),
                        in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
        .accessibilityIdentifier("reading.ziwei")
        .id("reading.ziwei")
    }

    // MARK: AI 解读

    private func timingCard(_ anchor: TimingAnchor) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("时 · 应期", systemImage: "hourglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Ink.text(scheme))
                Spacer(minLength: 8)
                Text("应期支 · \(anchor.branchName)")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Ink.secondaryText(scheme))
            }

            Text(anchor.headline)
                .font(.serif(17, weight: .semibold))
                .foregroundStyle(Ink.cinnabar)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                ForEach(Array(anchor.rows.enumerated()), id: \.offset) { pair in
                    HStack(alignment: .top, spacing: 10) {
                        Text(pair.element.label)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .frame(width: 34, alignment: .leading)
                        Text(pair.element.value)
                            .font(.system(size: 12))
                            .lineSpacing(3)
                            .foregroundStyle(Ink.text(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 6)
                    if pair.offset < anchor.rows.count - 1 {
                        Divider().opacity(0.4)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 2)
            .background(.white.opacity(scheme == .dark ? 0.05 : 0.45),
                        in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
        .accessibilityIdentifier("reading.timing")
        .id("reading.timing")
    }

    private var aiCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("解 · 落到实处", systemImage: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Ink.text(scheme))
                Spacer(minLength: 8)
                if aiText != nil {
                    Text(aiLabel ?? "\(state.aiConfig.providerName) · \(state.aiConfig.model)")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                } else {
                    Text(state.aiConfig.ready ? "待生成" : "未接入")
                        .font(.system(size: 10.5))
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.white.opacity(scheme == .dark ? 0.08 : 0.6), in: Capsule())
                        .foregroundStyle(Ink.secondaryText(scheme))
                }
            }

            let drafting = aiBusy && !(aiText ?? "").isEmpty

            if aiBusy && !drafting {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("正在把你的卦和命盘写成人话…")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Ink.secondaryText(scheme))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
            } else if let aiText {
                ForEach(Array(aiParagraphs(aiText).enumerated()), id: \.offset) { pair in
                    VStack(alignment: .leading, spacing: 4) {
                        if !pair.element.lead.isEmpty {
                            Text(pair.element.lead)
                                .font(.system(size: 11, weight: .semibold))
                                .tracking(1)
                                .foregroundStyle(Ink.cinnabar.opacity(0.85))
                        }
                        Text(pair.element.body)
                            .font(.serif(14))
                            .lineSpacing(5)
                            .foregroundStyle(Ink.text(scheme))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if drafting {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.mini)
                        Text("正在往下写…")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.top, 2)
                }
            } else {
                Text(aiHint)
                    .font(.system(size: 12.5))
                    .lineSpacing(4)
                    .foregroundStyle(Ink.secondaryText(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let aiError {
                Text(aiError)
                    .font(.system(size: 12))
                    .lineSpacing(3)
                    .foregroundStyle(Ink.bad)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !aiBusy {
                Button(action: generate) {
                    Text(aiText == nil ? "生成解读" : "重新生成")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(state.aiConfig.ready ? .white : Ink.cinnabar)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background {
                            if state.aiConfig.ready {
                                Capsule().fill(Ink.cinnabar)
                            } else {
                                Capsule().fill(Ink.cinnabar.opacity(0.12))
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("reading.generateAI")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
        .accessibilityIdentifier("reading.ai")
        .id("reading.ai")
    }

    private var aiHint: String {
        if state.natal == nil {
            return "录一次生辰，这段解读就会连着你的命盘一起说：这件事落在哪一宫、是不是当前大限的主线、今年力度够不够，给出的建议也会更贴身。"
        }
        if !state.aiConfig.ready {
            return "接上你自己的大模型（在「设置 · 解读来源」里填服务商与 API Key），这段会照着你的卦、你的命盘和当前大限流年，写一份落到实处的解读。"
        }
        return "已经把你的卦、命盘与当前大限流年打包好了。生成时会发给模型；包里只有算好的结论，没有出生年月日时。"
    }

    /// 模型按固定五段写，这里把段首的领句挑出来排成小标题
    private func aiParagraphs(_ text: String) -> [(lead: String, body: String)] {
        let labels = ["一句话定调", "为什么是这个结果", "你现在走到哪一段", "具体怎么做", "一句提醒"]
        return text.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .map { line in
                for label in labels where line.hasPrefix(label) {
                    let rest = String(line.dropFirst(label.count))
                        .trimmingCharacters(in: CharacterSet(charactersIn: "：: 、,"))
                    return (label, rest)
                }
                return ("", line)
            }
    }

    /// 已经生成过的就取回来：同一课重看不重新花钱
    private func restoreCachedReading() {
        guard aiText == nil else { return }
        guard let entry = AIReadingStore.shared.entry(for: AIReadingStore.fingerprint(factPack: factPack)) else { return }
        aiText = entry.text
        aiLabel = entry.label
    }

    private func generate() {
        guard state.aiConfig.ready else {
            state.tab = 3
            return
        }
        let pack = factPack
        let fingerprint = AIReadingStore.fingerprint(factPack: pack)
        let config = state.aiConfig
        let label = "\(config.providerName) · \(config.model)"
        let askedText = asked

        aiBusy = true
        aiError = nil
        aiText = ""
        aiLabel = label

        Task {
            do {
                // 边收边显示，写完再落盘 —— 即使中途离开这一页，结果也留得住
                let text = try await AIInterpreter.interpret(
                    factPack: pack, question: askedText, config: config,
                    onDelta: { delta in aiText = (aiText ?? "") + delta })
                AIReadingStore.shared.store(.init(text: text, label: label, savedAt: Date()),
                                            for: fingerprint)
                await MainActor.run {
                    aiText = text
                    aiBusy = false
                }
            } catch is CancellationError {
                await MainActor.run { aiBusy = false }
            } catch {
                await MainActor.run {
                    // 断在半路也把已经写出来的留着，但不算成一份完整解读
                    if aiText?.isEmpty == true { aiText = nil }
                    aiError = error.localizedDescription
                    aiBusy = false
                }
            }
        }
    }
}
