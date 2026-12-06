import Foundation

/// 流年层（三合派口径）。
///
/// 本命盘给出的是「一生」的结构，流年层给出的是「现在走到哪儿」——
/// App 里「结合命盘、按走到的大限与流年给建议」用的就是这一层。
///
/// 口径：
/// - **大限宫**：由虚岁落在哪一段十年决定，方向与起限岁数都来自本命盘
/// - **流年命宫**：本年地支所在之宫（丙午年即午宫）
/// - **流年四化**：由流年天干取，与本命四化同一张表
/// - **虚岁**：流年农历年 − 生年农历年 + 1
///
/// 宫位索引沿用本项目约定：一律以寅宫为 0，顺时针递增。
public struct ZiweiAnnual: Sendable {
    /// 流年天干索引
    public let yearStem: Int
    /// 流年地支索引（0=子）
    public let yearBranch: Int
    /// 虚岁
    public let xuSui: Int
    /// 流年命宫所在宫位
    public let soulIndex: Int
    /// 当前大限所在宫位；未排上时（超出大限表）为 -1
    public let decadalIndex: Int
    /// 当前大限的起限岁数；未排上时为 -1
    public let decadalStart: Int
    /// 流年四化：禄、权、科、忌四星，取值为 ZiweiConst.allStars 的索引
    public let fourTransformations: [Int]
    /// 流年十二宫名，下标即宫位索引
    public let palaceNames: [String]

    public var yearName: String {
        ZiweiConst.stems[yearStem] + ZiweiConst.branches[yearBranch]
    }

    /// 某宫在流年盘里的宫名
    public func palaceName(at index: Int) -> String {
        ZiweiConst.palaceNames[ZiweiEngine.fixIndex(index - soulIndex)]
    }
}

public extension ZiweiEngine {

    /// 排流年层。
    /// - Parameters:
    ///   - chart: 本命盘
    ///   - birthLunarYear: 出生农历年（虚岁基准）
    ///   - year: 目标农历年
    static func annual(_ chart: ZiweiChart, birthLunarYear: Int, year: Int) -> ZiweiAnnual {
        let yearStem = fixIndex(year - 4, 10)
        let yearBranch = fixIndex(year - 4, 12)
        // 流年命宫：年支所在之宫。寅宫索引 0、子为 0，故减 2。
        let soulIndex = fixIndex(yearBranch - 2)
        let xuSui = year - birthLunarYear + 1

        var decadalIndex = -1
        for i in 0..<12 {
            let start = chart.decadalStart[i]
            if start >= 0, xuSui >= start, xuSui < start + 10 { decadalIndex = i }
        }

        var palaceNames = [String](repeating: "", count: 12)
        for i in 0..<12 { palaceNames[i] = ZiweiConst.palaceNames[fixIndex(i - soulIndex)] }

        return ZiweiAnnual(
            yearStem: yearStem,
            yearBranch: yearBranch,
            xuSui: xuSui,
            soulIndex: soulIndex,
            decadalIndex: decadalIndex,
            decadalStart: decadalIndex >= 0 ? chart.decadalStart[decadalIndex] : -1,
            fourTransformations: ZiweiConst.fourTransformations[yearStem],
            palaceNames: palaceNames
        )
    }
}
