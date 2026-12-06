import Foundation
import LifaCore
import QiguaCore
import ZiweiCore

/// 应期锚：把卦给出的「什么时候」钉到命盘的时间轴上。
///
/// 这一层只做两件事 —— **换算** 与 **对照**，不下新的吉凶：
/// 吉凶仍由三法合断给，应期锚只回答「这件事的时间坐标落在哪一格」。
///
/// ## 一、取应期支（三取一，按序判定）
///
/// | 用神状态 | 应期支 | 依据 |
/// |---|---|---|
/// | 逢旬空 | 填实之支 | 空则待填，填实之日方能用事 |
/// | 发动 | 变爻之支 | 动必有变，以所化之支为期 |
/// | 安静 | 冲用神之支 | 静则待冲，逢冲方动 |
///
/// 这三条是六爻断应期的通行取法，本应用按「空 → 动 → 静」的次序取一条，不叠加。
///
/// ## 二、远近三层
///
/// 应期有远近：**近应日、中应月、远应年**，取的是同一个地支。
/// 日取日支、月取节气月建、年取农历年支（与命盘同口径，正月初一换年）。
///
/// ## 三、对到命盘上
///
/// 应期年 → 虚岁 → 大限宫；该年的流年命宫与流年四化落宫，再与所问之事的宫位对照。
/// 于是能回答「这件事是不是正好落在你这一段上」，而不再只是一句「数日内」。
struct TimingAnchor {
    struct Row: Identifiable {
        let id = UUID()
        let label: String
        let value: String
    }

    /// 与卦相合后的一句话
    let headline: String
    /// 白话说明
    let narrative: String
    /// 推导明细，逐条可核对
    let rows: [Row]

    let branchName: String
    let branchRule: String
    let dayNote: String
    /// 近应日的一行短标签（如「10月7日」），列表里用
    let dayShort: String
    let monthNote: String
    let yearNote: String
}

extension TimingAnchor {

    private static let chongOffset = 6

    private static func fixIndex(_ i: Int, _ n: Int) -> Int { ((i % n) + n) % n }

    private static func civilDate(_ instant: Double) -> (y: Int, m: Int, d: Int) {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        let date = Date(timeIntervalSince1970: instant / 1000)
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return (c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// 某个地支当令的节气月：返回该月的起讫时刻（起于「节」，止于下一个「节」）。
   private static func monthSpan(branch: Int, after ms: Double) -> (start: Double, end: Double)? {
        // 十二「节」→ 月支：小寒(0)→丑、立春(2)→寅 … 大雪(22)→子，即 月支 = 节序/2 + 1（mod 12）
        let thisYear = civilDate(ms).y
        var boundaries: [(t: Double, term: Int)] = []
        for y in [thisYear - 1, thisYear, thisYear + 1, thisYear + 2] {
            for i in SolarTerms.Index.allCases where i.isMonthBoundary {
                boundaries.append((SolarTerms.instant(year: y, index: i), i.rawValue))
            }
        }
        boundaries.sort { $0.t < $1.t }

        func monthBranch(_ termRaw: Int) -> Int { fixIndex(termRaw / 2 + 1, 12) }

        // 优先取「正在进行中的这个月建」——若所求之支正是当令，就是眼下这一月
        let index: Int?
        if let current = boundaries.lastIndex(where: { $0.t <= ms }),
           monthBranch(boundaries[current].term) == branch {
            index = current
        } else {
            index = boundaries.firstIndex { $0.t > ms && monthBranch($0.term) == branch }
        }
        guard let start = index, start + 1 < boundaries.count else { return nil }
        return (boundaries[start].t, boundaries[start + 1].t)
    }

    /// 农历年支为 branch 的最近一年（含当年）
    private static func nextYear(branch: Int, from lunarYear: Int) -> Int {
        for step in 0..<13 {
            let y = lunarYear + step
            if fixIndex(y - 4, 12) == branch { return y }
        }
        return lunarYear
    }

    /// 主函数。reading 决定应期，natal 决定这一课落在哪一段（可缺）
    static func make(reading: QiguaReading, natal: NatalChart?) -> TimingAnchor {
        let yong = reading.yongShen
        let castMs = reading.moment.instant.timeIntervalSince1970 * 1000

        // ── 一、取应期支 ──
        let branch: Int
        let branchRule: String
        if yong.isKong {
            branch = yong.branch
            branchRule = "用神\(yong.liuQin)（\(yong.branchName)）逢旬空 \(reading.moment.xunKongName)，空则待填 —— 取填实之支「\(yong.branchName)」。"
        } else if yong.isMoving, let changed = yong.changedBranch {
            branch = changed
            branchRule = "用神\(yong.liuQin)（\(yong.branchName)）发动，动必有变 —— 取所化之支「\(GanZhi.branches[changed])」。"
        } else if yong.isMoving {
            branch = yong.branch
            branchRule = "用神\(yong.liuQin)（\(yong.branchName)）发动而无变爻 —— 取本爻之支「\(yong.branchName)」。"
        } else {
            branch = fixIndex(yong.branch + chongOffset, 12)
            branchRule = "用神\(yong.liuQin)（\(yong.branchName)）安静不动，静则待冲 —— 取冲用神之支「\(GanZhi.branches[branch])」。"
        }
        let branchName = GanZhi.branches[branch]

        // ── 二、远近三层 ──
        let dayNote: String
        let dayShort: String
        if let nk = GanZhiCalculator.nextDay(fromMillis: castMs, branches: [branch]) {
            let d = civilDate(nk.millis)
            let when = nk.days <= 1 ? "明天" : "约 \(nk.days) 天后"
            dayNote = "\(d.m)月\(d.d)日（\(GanZhi.branches[nk.branch])日），\(when)"
            dayShort = "\(d.m)月\(d.d)日"
        } else {
            dayNote = "半个月内未见这一支，日子上不急"
            dayShort = "—"
        }

        let monthNote: String
        if let span = monthSpan(branch: branch, after: castMs) {
            let a = civilDate(span.start)
            let b = civilDate(span.end)
            let days = Int((span.start - castMs) / 86_400_000.0)
            monthNote = days <= 0
                ? "正在\(branchName)月建（\(a.m)月\(a.d)日起，至 \(b.m)月\(b.d)日交节）"
                : "\(a.m)月\(a.d)日起（\(branchName)月建），至 \(b.m)月\(b.d)日交节为止，距今 \(days) 天"
        } else {
            monthNote = "—"
        }

        let nowLunarYear = reading.moment.lunar.year
        let targetYear = nextYear(branch: branch, from: nowLunarYear)
        let yearStem = fixIndex(targetYear - 4, 10)
        let yearName = ZiweiConst.stems[yearStem] + branchName
        let yearGap = targetYear - nowLunarYear
        let yearNote = yearGap == 0
            ? "\(yearName)年，就在今年"
            : "\(yearName)年，距今 \(yearGap) 年"

        // ── 三、对到命盘上 ──
        var rows: [Row] = [
            Row(label: "取支", value: branchRule),
            Row(label: "应日", value: dayNote),
            Row(label: "应月", value: monthNote),
            Row(label: "应年", value: yearNote)
        ]

        var decadalLine = "这一课起于\(reading.moment.lunar.year)年，应为\(yearName)年。"
        var annualLine = ""
        var headline = "时间坐标落在「\(branchName)」：近应\(branchName)日，中应\(branchName)月，远应\(branchName)年。"
        var narrative = """
        卦定顺逆，时辰定坐标。这一课按上面的取支规则定出应期支「\(branchName)」：
        近应\(branchName)日 —— \(dayNote)；
        中应\(branchName)月 —— \(monthNote)；
        远应\(branchName)年 —— \(yearNote)。
        """

        if let natal {
            if let nowAnnual = natal.annual(at: reading.moment.instant) {
                let targetAnnual = ZiweiEngine.annual(natal.chart,
                                                      birthLunarYear: natal.birthLunar.year,
                                                      year: targetYear)
                let nowDecadal = nowAnnual.decadalIndex
                let nowDecadalName = nowDecadal >= 0
                    ? ZiweiConst.palaceLabel(natal.chart.palaceName(at: nowDecadal)) : "—"
                let nowStart = nowAnnual.decadalStart
                let nowEnd = nowStart >= 0 ? nowStart + 9 : -1

                let targetDecadalName = targetAnnual.decadalIndex >= 0
                    ? ZiweiConst.palaceLabel(natal.chart.palaceName(at: targetAnnual.decadalIndex)) : "—"
                let sameDecadal = targetAnnual.decadalIndex == nowDecadal && targetAnnual.decadalIndex >= 0

                decadalLine = sameDecadal
                    ? "本课起于虚岁 \(nowAnnual.xuSui)，落在\(nowDecadalName)这十年（\(nowStart)–\(nowEnd) 岁）；应期那年虚岁 \(targetAnnual.xuSui)，仍在同一段大限内。"
                    : "本课起于虚岁 \(nowAnnual.xuSui)（\(nowDecadalName)，\(nowStart)–\(nowEnd) 岁）；应期那年虚岁 \(targetAnnual.xuSui)，已经走到\(targetDecadalName)，是下一段大限的事了——不必急着在这一段里求结果。"

                // 事宫
                let matterName = ZiweiInsight.matterPalaceName(for: reading.category)
                let matterIndex = ZiweiEngine.fixIndex(
                    natal.chart.soulIndex + (ZiweiConst.palaceNames.firstIndex(of: matterName) ?? 0))
                let matterLabel = ZiweiConst.palaceLabel(matterName)

                var hits: [String] = []
                let kinds = ["禄", "权", "科", "忌"]
                for (k, starIndex) in targetAnnual.fourTransformations.enumerated() {
                    let star = ZiweiConst.allStars[starIndex]
                    if let palace = starPalace(of: star, in: natal.chart),
                       palace == matterIndex {
                        hits.append("\(star)化\(kinds[k])")
                    }
                }

                var parts: [String] = []
                if targetAnnual.soulIndex == matterIndex {
                    parts.append("那一年的流年命宫，正落在\(matterLabel)上 —— 这件事到那年会被推到台前")
                } else {
                    parts.append("那一年的流年命宫在\(ZiweiConst.palaceLabel(natal.chart.palaceName(at: targetAnnual.soulIndex)))，不在\(matterLabel)")
                }
                if hits.isEmpty {
                    parts.append("流年四化没有落到\(matterLabel)")
                } else {
                    parts.append("流年四化里\(hits.joined(separator: "、"))入\(matterLabel)，那一年这一段是有力度的")
                }
                annualLine = parts.joined(separator: "；") + "。"

                rows.append(Row(label: "大限", value: decadalLine))
                rows.append(Row(label: "流年", value: annualLine))

                headline = sameDecadal && targetAnnual.soulIndex == matterIndex
                    ? "时间坐标落在「\(branchName)」，那一年正压在你这一段大限、又逢流年命宫到事宫。"
                    : (sameDecadal
                       ? "时间坐标落在「\(branchName)」，仍在你这一段大限之内。"
                       : "时间坐标落在「\(branchName)」，那已经走出这一段大限。")

                narrative = """
                卦定顺逆，命盘定你在哪一段。这一课的应期支取「\(branchName)」——近应\(branchName)日、中应\(branchName)月、远应\(branchName)年。

                \(decadalLine)\(annualLine)
                """
            }
        } else {
            rows.append(Row(label: "命盘", value: "没有录生辰，只能给到日、月、年三层时间坐标；录一次生辰就能对上大限与流年。"))
        }

        return TimingAnchor(headline: headline, narrative: narrative, rows: rows,
                            branchName: branchName, branchRule: branchRule,
                            dayNote: dayNote, dayShort: dayShort,
                            monthNote: monthNote, yearNote: yearNote)
    }

    private static func starPalace(of starName: String, in chart: ZiweiChart) -> Int? {
        if let starIndex = ZiweiConst.majorStars.firstIndex(of: starName) {
            let p = chart.starPalaces[starIndex]
            return p >= 0 ? p : nil
        }
        if let miscIndex = ZiweiConst.miscStars.firstIndex(of: starName) {
            let p = chart.miscStarPalace[miscIndex]
            return p >= 0 ? p : nil
        }
        return nil
    }
}
