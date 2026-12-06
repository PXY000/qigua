import SwiftUI
import LifaCore
import ZiweiCore

/// 本命命盘。
///
/// 这一页回答的是「我是谁、现在走到哪一段」——起课页回答「这件事此刻怎么样」。
/// 两边合起来，才有「同一件事，在别人身上是机会，在你身上是消耗」这种区别。
struct ChartView: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    /// 从起课页以 sheet 打开时，自带头部与关闭按钮
    var inSheet: Bool = false

    @State private var editing = false
    @State private var selection: PalaceSelection?

    private var natal: NatalChart? {
        state.birth.flatMap(NatalChart.init(profile:))
    }

    var body: some View {
        Group {
            if inSheet {
                NavigationStack {
                    content
                        .navigationTitle("本命命盘")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("完成") { dismiss() }
                            }
                        }
                }
            } else {
                content
            }
        }
        .sheet(isPresented: $editing) {
            BirthEditor()
        }
        .sheet(item: $selection) { item in
            if let natal {
                PalaceDetail(natal: natal, index: item.id)
                    .presentationDetents([.medium])
            }
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !inSheet {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("本命命盘")
                            .font(.serif(30, weight: .bold))
                            .foregroundStyle(Ink.text(scheme))
                        Text("你在哪一段，这一课就落在哪里")
                            .font(.system(size: 13))
                            .foregroundStyle(Ink.secondaryText(scheme))
                    }
                    .padding(.top, 4)
                }
                if let natal {
                    ZiweiBoard(natal: natal, annual: natal.annual(at: Date())) { index in
                        selection = PalaceSelection(id: index)
                    }
                    .accessibilityIdentifier("chart.board")
                    legend
                    summaryCard(natal)
                    privacyNote
                } else {
                    emptyCard
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(Ink.paper(scheme).ignoresSafeArea())
    }

    // MARK: 未录入

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "circle.hexagongrid.circle")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(Ink.cinnabar)
                VStack(alignment: .leading, spacing: 4) {
                    Text("还没有排盘")
                        .font(.serif(19, weight: .semibold))
                        .foregroundStyle(Ink.text(scheme))
                    Text("录一次生辰，往后每一课都会连着你的命盘一起看。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Ink.secondaryText(scheme))
                }
            }
            Text("生辰只保存在这台手机上（加密存放），不会上传，也不会写进发给大模型的内容里。")
                .font(.system(size: 11.5))
                .lineSpacing(3)
                .foregroundStyle(.tertiary)
            Button {
                editing = true
            } label: {
                Text("录入生辰")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        LinearGradient(colors: [Ink.cinnabar, Ink.cinnabar.opacity(0.78)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: Capsule(style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("chart.enterBirth")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }

    // MARK: 摘要

    private func summaryCard(_ natal: NatalChart) -> some View {
        let profile = natal.profile
        let annual = natal.annual(at: Date())
        let solar = profile.solar

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("命盘提要")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.5)
                    .foregroundStyle(Ink.secondaryText(scheme))
                Spacer()
                Button("改生辰") { editing = true }
                    .font(.system(size: 12))
                    .foregroundStyle(Ink.cinnabar)
            }

            VStack(spacing: 0) {
                summaryRow("性别", profile.isFemale ? "坤造（女）" : "乾造（男）")
                summaryRow("公历", solar.map { "\($0.year)年\($0.month)月\($0.day)日" } ?? "—")
                summaryRow("农历", "\(natal.birthLunar.year)年\(natal.birthLunar.monthName)\(natal.birthLunar.dayName)")
                summaryRow("时辰", profile.hourBranchName)
                summaryRow("五行局", natal.fiveElementsName)
                summaryRow("命宫", ZiweiConst.palaceLabel(natal.chart.palaceName(at: natal.chart.soulIndex))
                           + (natal.soulStars.isEmpty ? "（空宫借对宫）" : " · \(natal.soulStars.joined(separator: "、"))"))
                summaryRow("身宫", ZiweiConst.palaceLabel(natal.chart.palaceName(at: natal.chart.bodyPalaceIndex)))
                if let annual {
                    summaryRow("现在", "虚岁 \(annual.xuSui) · \(annual.yearName)年")
                    summaryRow("大限", ZiweiConst.palaceLabel(natal.chart.palaceName(at: max(annual.decadalIndex, 0)))
                               + (annual.decadalStart >= 0 ? " · \(annual.decadalStart)–\(annual.decadalStart + 9) 岁" : ""))
                    summaryRow("流年", ZiweiConst.palaceLabel(natal.chart.palaceName(at: annual.soulIndex)))
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }

    private func summaryRow(_ key: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(key)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: 52, alignment: .leading)
            Text(value)
                .font(.system(size: 13.5))
                .foregroundStyle(Ink.text(scheme))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 7)
    }

    // MARK: 图例

    private var legend: some View {
        HStack(spacing: 12) {
            legendItem("命", Ink.cinnabar)
            legendItem("身", Ink.gold)
            legendItem("大限", Ink.gold.opacity(0.5))
            legendItem("流年", Ink.indigo)
            Text("四化：禄 · 权 · 科 · 忌")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
    }

    private func legendItem(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 5).padding(.vertical, 1)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 3))
    }

    private var privacyNote: some View {
        Text("排盘用三合派口径：年干支按农历年（正月初一）换年，闰月十五之后作次月，时辰用固定东八区标准时。生辰加密存在本机，不上传。")
            .font(.system(size: 10.5))
            .lineSpacing(3)
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 4)
    }
}

struct PalaceSelection: Identifiable {
    let id: Int
}

// MARK: - 十二宫盘面

/// 传统排法：上排巳午未申，右列酉戌，下排亥子丑寅（自右向左），左列卯辰。
/// 宫位索引一律以寅宫为 0、顺时针递增。
struct ZiweiBoard: View {
    let natal: NatalChart
    let annual: ZiweiAnnual?
    var onSelect: (Int) -> Void = { _ in }

    @Environment(\.colorScheme) private var scheme

    private static let ring: [[Int?]] = [
        [3, 4, 5, 6],
        [2, nil, nil, 7],
        [1, nil, nil, 8],
        [0, 11, 10, 9]
    ]

    private let gap: CGFloat = 4
    private let cellHeight: CGFloat = 84

    var body: some View {
        VStack(spacing: gap) {
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(0..<4, id: \.self) { col in
                        if let index = Self.ring[row][col] {
                            cell(index)
                        } else {
                            Color.clear.frame(maxWidth: .infinity).frame(height: cellHeight)
                        }
                    }
                }
            }
        }
        .overlay {
            GeometryReader { geo in
                let w = (geo.size.width - gap * 3) / 4
                let h = (geo.size.height - gap * 3) / 4
                core
                    .frame(width: w * 2 + gap, height: h * 2 + gap)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
    }

    // MARK: 单宫

    private func cell(_ index: Int) -> some View {
        let chart = natal.chart
        let ownStars = chart.majorStars(at: index)
        let borrowed = ownStars.isEmpty
        let stars = borrowed ? chart.majorStars(at: chart.borrowedFrom[index]) : ownStars
        let isSoul = index == chart.soulIndex
        let isBody = index == chart.bodyPalaceIndex
        let isDecadal = annual?.decadalIndex == index
        let isAnnual = annual?.soulIndex == index
        let trans = natal.transformations(at: index)
        let miscCount = chart.miscStars(at: index).count

        return Button {
            onSelect(index)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 3) {
                    Text(chart.palaceName(at: index))
                        .font(.system(size: 9.5, weight: isSoul ? .bold : .medium))
                        .foregroundStyle(isSoul ? Ink.cinnabar : Ink.secondaryText(scheme))
                        .lineLimit(1)
                    if isBody { tag("身", Ink.gold) }
                    Spacer(minLength: 0)
                    Text(ganZhi(index))
                        .font(.system(size: 8))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                if stars.isEmpty {
                    Text("空宫")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                } else {
                    VStack(alignment: .leading, spacing: 1) {
                        ForEach(stars, id: \.self) { star in
                            HStack(spacing: 2) {
                                Text(star)
                                    .font(.serif(12.5, weight: .medium))
                                    .foregroundStyle(Ink.text(scheme))
                                    .lineLimit(1)
                                if let mark = trans.first(where: { $0.star == star }) {
                                    Text(mark.kind)
                                        .font(.system(size: 7.5, weight: .bold))
                                        .foregroundStyle(transformColor(mark.kind))
                                }
                            }
                        }
                    }
                }

                Spacer(minLength: 0)

                HStack(spacing: 3) {
                    if borrowed { tag("借", Ink.indigo) }
                    if miscCount > 0 {
                        Text("\(miscCount)辅")
                            .font(.system(size: 8))
                            .foregroundStyle(.tertiary)
                    }
                    Spacer(minLength: 0)
                    if let start = chart.decadalStartAge(at: index) {
                        Text("\(start)–\(start + 9)")
                            .font(.system(size: 8))
                            .monospacedDigit()
                            .foregroundStyle(isDecadal ? Ink.gold : Color.secondary.opacity(0.7))
                    }
                }
            }
            .padding(.horizontal, 5)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: cellHeight)
            .background(background(index: index, isDecadal: isDecadal))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                    .strokeBorder(borderColor(index: index, isSoul: isSoul, isAnnual: isAnnual),
                                  style: isAnnual && !isSoul
                                    ? StrokeStyle(lineWidth: 1, dash: [3, 2])
                                    : StrokeStyle(lineWidth: isSoul ? 1.4 : 0.8))
            }
            .contentShape(RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func background(index: Int, isDecadal: Bool) -> some View {
        RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
            .fill(isDecadal
                  ? Ink.gold.opacity(scheme == .dark ? 0.16 : 0.20)
                  : Color.white.opacity(scheme == .dark ? 0.05 : 0.42))
    }

    private func borderColor(index: Int, isSoul: Bool, isAnnual: Bool) -> Color {
        if isSoul { return Ink.cinnabar.opacity(0.75) }
        if isAnnual { return Ink.indigo.opacity(0.7) }
        return Ink.hairline(scheme)
    }

    private func tag(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 7.5, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 3).padding(.vertical, 0.5)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 3))
    }

    private func transformColor(_ kind: String) -> Color {
        switch kind {
        case "禄": return Ink.good
        case "权": return Ink.indigo
        case "科": return Ink.gold
        default: return Ink.bad
        }
    }

    /// 宫位天干地支：寅宫天干由五虎遁推得，之后逐宫顺行
    private func ganZhi(_ index: Int) -> String {
        let tiger = ZiweiConst.tigerRule[natal.chart.yearStem]
        let stem = ZiweiEngine.fixIndex(tiger + index, 10)
        let branch = ZiweiEngine.fixIndex(index + 2, 12)
        return ZiweiConst.stems[stem] + ZiweiConst.branches[branch]
    }

    // MARK: 中宫

    private var core: some View {
        let profile = natal.profile
        return VStack(spacing: 5) {
            Text(profile.isFemale ? "坤造" : "乾造")
                .font(.system(size: 10))
                .foregroundStyle(Ink.secondaryText(scheme))
            Text(verbatim: "\(String(natal.birthLunar.year)) \(natal.birthLunar.monthName)\(natal.birthLunar.dayName)")
                .font(.serif(12))
                .foregroundStyle(Ink.text(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(profile.hourBranchName)
                .font(.system(size: 11))
                .foregroundStyle(Ink.text(scheme))
            Text(natal.fiveElementsName)
                .font(.serif(13, weight: .semibold))
                .foregroundStyle(Ink.cinnabar)
            if let annual {
                Divider().opacity(0.4).padding(.horizontal, 12)
                Text("虚岁 \(annual.xuSui) · \(annual.yearName)")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Ink.text(scheme))
                Text(annual.decadalStart >= 0
                     ? "大限 \(annual.decadalStart)–\(annual.decadalStart + 9) 岁"
                     : "已出大限表")
                    .font(.system(size: 9.5))
                    .foregroundStyle(Ink.secondaryText(scheme))
            }
        }
        .padding(6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.opacity(scheme == .dark ? 0.06 : 0.55),
                    in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.inner, style: .continuous)
                .strokeBorder(Ink.hairline(scheme), lineWidth: 0.8)
        }
    }
}

// MARK: - 宫位详情

struct PalaceDetail: View {
    let natal: NatalChart
    let index: Int

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    private var chart: ZiweiChart { natal.chart }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(ZiweiConst.palaceLabel(chart.palaceName(at: index)))
                            .font(.serif(26, weight: .bold))
                            .foregroundStyle(Ink.text(scheme))
                        Text("\(ganZhi) · \(branchName)宫 · 大限 \(decadalText)")
                            .font(.system(size: 12))
                            .foregroundStyle(Ink.secondaryText(scheme))
                    }

                    detailCard("主星", starsText)
                    detailCard("辅煞", miscText)
                    if chart.isEmptyPalace[index] {
                        detailCard("空宫", "本宫无主星，借对宫\(ZiweiConst.palaceLabel(chart.palaceName(at: chart.borrowedFrom[index])))的主星论。")
                    }
                    detailCard("生年四化", transformText)
                    detailCard("大限", decadalText + "（每宫十年）")
                }
                .padding(18)
            }
            .background(Ink.paper(scheme).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private var ganZhi: String {
        let tiger = ZiweiConst.tigerRule[chart.yearStem]
        return ZiweiConst.stems[ZiweiEngine.fixIndex(tiger + index, 10)]
            + ZiweiConst.branches[ZiweiEngine.fixIndex(index + 2, 12)]
    }

    private var branchName: String { ZiweiConst.branches[ZiweiEngine.fixIndex(index + 2, 12)] }

    private var decadalText: String {
        guard let start = chart.decadalStartAge(at: index) else { return "未排上" }
        return "\(start)–\(start + 9) 岁"
    }

    private var starsText: String {
        let own = chart.majorStars(at: index)
        if own.isEmpty {
            let borrowed = chart.majorStars(at: chart.borrowedFrom[index])
            return borrowed.isEmpty ? "无主星" : "空宫，借\(ZiweiConst.palaceLabel(chart.palaceName(at: chart.borrowedFrom[index])))：\(borrowed.joined(separator: "、"))"
        }
        return own.joined(separator: "、")
    }

    private var miscText: String {
        let misc = chart.miscStars(at: index)
        return misc.isEmpty ? "无" : misc.joined(separator: "、")
    }

    private var transformText: String {
        let t = natal.transformations(at: index)
        return t.isEmpty ? "无" : t.map { "\($0.star)化\($0.kind)" }.joined(separator: "、")
    }

    private func detailCard(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(Ink.cinnabar.opacity(0.85))
            Text(body)
                .font(.system(size: 14))
                .lineSpacing(4)
                .foregroundStyle(Ink.text(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassSurface()
    }
}

// MARK: - 生辰录入

struct BirthEditor: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dismiss) private var dismiss

    @State private var draft: BirthProfile = BirthProfile(year: 1990, month: 6, day: 15,
                                                         hourBranch: 6, isFemale: false)
    @State private var solarDate: Date = BirthEditor.defaultSolarDate

    static let defaultSolarDate: Date = {
        var c = DateComponents()
        c.year = 1990; c.month = 6; c.day = 15
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        return cal.date(from: c) ?? Date()
    }()

    private let solarRange: ClosedRange<Date> = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        let lo = cal.date(from: DateComponents(year: 1900, month: 1, day: 31))!
        let hi = cal.date(from: DateComponents(year: 2100, month: 12, day: 31))!
        return lo...hi
    }()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    card("历法") {
                        Picker("历法", selection: $draft.calendar) {
                            ForEach(BirthProfile.CalendarKind.allCases, id: \.self) { kind in
                                Text(kind.title).tag(kind)
                            }
                        }
                        .pickerStyle(.segmented)
                        Text(draft.calendar == .solar
                             ? "按身份证上的出生日期填即可，本机自动换算农历。"
                             : "按老人报的农历生日填，闰月要勾上「闰月」。")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }

                    card("生日") {
                        if draft.calendar == .solar {
                            DatePicker("出生日期", selection: $solarDate,
                                       in: solarRange, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .environment(\.locale, Locale(identifier: "zh_CN"))
                                .onChange(of: solarDate) { _, new in syncFromSolar(new) }
                        } else {
                            lunarPicker
                        }
                    }

                    card("时辰") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6),
                                  spacing: 6) {
                            ForEach(0..<12, id: \.self) { h in
                                Button {
                                    draft.hourBranch = h
                                } label: {
                                    Text(GanZhi.branches[h])
                                        .font(.system(size: 13, weight: draft.hourBranch == h ? .semibold : .regular))
                                        .foregroundStyle(draft.hourBranch == h ? .white : Ink.secondaryText(scheme))
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 34)
                                        .background {
                                            if draft.hourBranch == h {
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

                    card("性别") {
                        Picker("性别", selection: $draft.isFemale) {
                            Text("男").tag(false)
                            Text("女").tag(true)
                        }
                        .pickerStyle(.segmented)
                        Text("紫微的大限顺逆按年支阴阳与男女定，这一项不能猜。")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }

                    if !draft.isValid {
                        Text("这个日期在农历表里不存在，检查一下月份与日子。")
                            .font(.system(size: 12))
                            .foregroundStyle(Ink.bad)
                    }

                    Button(action: save) {
                        Text("保存并排盘")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                LinearGradient(colors: [Ink.cinnabar, Ink.cinnabar.opacity(0.78)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: Capsule(style: .continuous))
                            .opacity(draft.isValid ? 1 : 0.4)
                    }
                    .buttonStyle(.plain)
                    .disabled(!draft.isValid)
                    .accessibilityIdentifier("chart.saveBirth")

                    if state.birth != nil {
                        Button(role: .destructive) {
                            state.setBirth(nil)
                            dismiss()
                        } label: {
                            Text("删除本机生辰资料")
                                .font(.system(size: 13))
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
            }
            .scrollIndicators(.hidden)
            .background(Ink.paper(scheme).ignoresSafeArea())
            .navigationTitle("录生辰")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .onAppear(perform: loadExisting)
    }

    private var lunarPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 0) {
                Picker("年", selection: $draft.year) {
                    ForEach(BirthProfile.yearRange, id: \.self) { y in
                        Text("\(String(y))年").tag(y)
                    }
                }
                .pickerStyle(.wheel)
                Picker("月", selection: $draft.month) {
                    ForEach(1...12, id: \.self) { m in
                        Text(LunarMonthName.name(m)).tag(m)
                    }
                }
                .pickerStyle(.wheel)
                Picker("日", selection: $draft.day) {
                    ForEach(1...30, id: \.self) { d in
                        Text(LunarDayName.name(d)).tag(d)
                    }
                }
                .pickerStyle(.wheel)
            }
            .frame(height: 120)
            .clipped()

            if draft.isLeapMonthAvailable {
                Toggle("闰\(LunarMonthName.name(draft.month))", isOn: $draft.isLeapMonth)
                    .font(.system(size: 13))
            } else if draft.isLeapMonth {
                Text("这一年没有闰\(LunarMonthName.name(draft.month))，已按平月算。")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .onAppear { draft.isLeapMonth = false }
            }
        }
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(Ink.secondaryText(scheme))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassSurface()
    }

    private func loadExisting() {
        guard let existing = state.birth else { return }
        draft = existing
        if existing.calendar == .solar,
           let date = existing.solar.flatMap({ solarDateFrom($0.year, $0.month, $0.day) }) {
            solarDate = date
        }
    }

    private func solarDateFrom(_ y: Int, _ m: Int, _ d: Int) -> Date? {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        return cal.date(from: DateComponents(year: y, month: m, day: d))
    }

    private func syncFromSolar(_ date: Date) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        let c = cal.dateComponents([.year, .month, .day], from: date)
        guard let y = c.year, let m = c.month, let d = c.day else { return }
        draft.calendar = .solar
        draft.year = y
        draft.month = m
        draft.day = d
        draft.isLeapMonth = false
    }

    private func save() {
        var profile = draft
        profile.savedAt = Date()
        if profile.calendar == .solar { syncFromSolar(solarDate) }
        guard profile.isValid else { return }
        state.setBirth(profile)
        dismiss()
    }
}

enum LunarMonthName {
    static func name(_ m: Int) -> String {
        let names = ["正月", "二月", "三月", "四月", "五月", "六月",
                     "七月", "八月", "九月", "十月", "冬月", "腊月"]
        return names[max(1, min(12, m)) - 1]
    }
}

enum LunarDayName {
    static func name(_ d: Int) -> String {
        LunarDate(year: 2000, month: 1, day: max(1, min(30, d)), isLeapMonth: false).dayName
    }
}
