import Foundation

/// 排盘输入。
///
/// 紫微斗数以农历为准，年干支按农历年（正月初一换年）计算，
/// 与八字用立春换年不同 —— 这是紫微与子平法的一个关键分界。
public struct ZiweiInput: Sendable, Equatable {
    /// 农历年（用于确定年干支）
    public var lunarYear: Int
    /// 农历月 1...12
    public var lunarMonth: Int
    /// 农历日 1...30
    public var lunarDay: Int
    /// 时辰地支索引：0=子 ... 11=亥
    public var hourBranch: Int
    public var isFemale: Bool
    /// 是否闰月
    public var isLeapMonth: Bool

    public init(lunarYear: Int, lunarMonth: Int, lunarDay: Int,
                hourBranch: Int, isFemale: Bool, isLeapMonth: Bool = false) {
        self.lunarYear = lunarYear
        self.lunarMonth = lunarMonth
        self.lunarDay = lunarDay
        self.hourBranch = hourBranch
        self.isFemale = isFemale
        self.isLeapMonth = isLeapMonth
    }
}

/// 排盘结果。所有「宫位索引」一律以寅宫为 0，顺时针递增：0=寅, 1=卯, ... 11=丑。
public struct ZiweiChart: Sendable {
    public let yearStem: Int
    public let yearBranch: Int
    /// 农历月索引（已按闰月规则修正）
    public let monthIndex: Int
    /// 命宫索引
    public let soulIndex: Int
    /// 身宫索引
    public let bodyIndex: Int
    /// 命宫天干
    public let soulStem: Int
    /// 命宫地支索引（0=子）
    public let soulBranch: Int
    /// 五行局：2 水二局、3 木三局、4 金四局、5 土五局、6 火六局
    public let fiveElements: Int
    public let ziweiIndex: Int
    public let tianfuIndex: Int
    /// 十四主星各自所在宫索引，顺序同 ZiweiConst.majorStars
    public let starPalaces: [Int]
    /// 四化四星索引（禄、权、科、忌），取值为 ZiweiConst.allStars 的索引
    public let fourTransformations: [Int]
    /// 十二宫的宫名，下标即宫位索引
    public let palaceNames: [String]
    /// 身宫所在宫位索引
    public let bodyPalaceIndex: Int
    /// 各宫是否没有主星（空宫）
    public let isEmptyPalace: [Bool]
    /// 空宫借对宫的来源宫位索引（非空宫为 -1）
    public let borrowedFrom: [Int]
    /// 各宫的起限岁数（大限起点），-1 表示未排上
    public let decadalStart: [Int]
    /// 各宫的大限宫干
    public let decadalStem: [Int]
    /// 各宫的大限宫支（地支索引，子=0）
    public let decadalBranch: [Int]
    /// 十六颗辅煞星所在宫位索引，顺序同 ZiweiConst.miscStars
    public let miscStarPalace: [Int]
    /// 大限顺行还是逆行（阳男阴女顺行、阴男阳女逆行）
    public let isDecadalForward: Bool

    /// 某宫位索引对应的宫名
    public func palaceName(at index: Int) -> String {
        ZiweiConst.palaceNames[ZiweiEngine.fixIndex(index - soulIndex)]
    }

    /// 某宫位内的主星
    public func majorStars(at palaceIndex: Int) -> [String] {
        starPalaces.enumerated()
            .filter { $0.element == palaceIndex }
            .map { ZiweiConst.majorStars[$0.offset] }
    }

    /// 某宫位的起限岁数（大限起点）
    public func decadalStartAge(at palaceIndex: Int) -> Int? {
        let v = decadalStart[palaceIndex]
        return v < 0 ? nil : v
    }

    /// 某宫内的辅煞星
    public func miscStars(at palaceIndex: Int) -> [String] {
        miscStarPalace.enumerated()
            .filter { $0.element == palaceIndex }
            .map { ZiweiConst.miscStars[$0.offset] }
    }

    public let isFemale: Bool
}

public enum ZiweiEngine {

    /// 环形取模（永远是 0..<max 的正数）
    @inlinable
    public static func fixIndex(_ index: Int, _ max: Int = 12) -> Int {
        let m = index % max
        return m < 0 ? m + max : m
    }

    /// 排盘主函数。
    /// - Parameter fixLeap: 闰月修正。为 true 时，闰月十五日之后按下一月计。
    public static func chart(_ input: ZiweiInput, fixLeap: Bool = true) -> ZiweiChart {
        let yearStem = fixIndex(input.lunarYear - 4, 10)
        let yearBranch = fixIndex(input.lunarYear - 4, 12)

        // ── 一、闰月修正 ──
        // 规则：闰月且已过十五日，则按下一月论（对应 iztro 的 fixLeap 行为）
        let needToAdd = input.isLeapMonth && fixLeap && input.lunarDay > 15
        let monthIndex = fixIndex(input.lunarMonth - 1 + (needToAdd ? 1 : 0))

        // ── 二、安命宫、身宫 ──
        // 寅起正月，顺数至生月；自生月宫起子时，逆数至生时为命宫，顺数至生时为身宫
        let soulIndex = fixIndex(monthIndex - input.hourBranch)
        let bodyIndex = fixIndex(monthIndex + input.hourBranch)

        // ── 三、命宫干支 ──
        // 寅宫天干用五虎遁由年干推得，命宫天干 = 寅宫天干 + 命宫索引
        let tigerStem = ZiweiConst.tigerRule[yearStem]
        let soulStem = fixIndex(tigerStem + soulIndex, 10)
        let soulBranch = fixIndex(soulIndex + 2, 12)

        // ── 四、定五行局 ──
        // 纳音口诀：甲乙丙丁一到五，子丑午未一来数，寅卯申酉二上走，辰巳戌亥三为足；
        //          干支相加多减五，五行木金水火土
        let stemNumber = soulStem / 2 + 1
        let branchNumber = fixIndex(soulBranch, 6) / 2 + 1
        var sum = stemNumber + branchNumber
        while sum > 5 { sum -= 5 }
        let fiveElements = [3, 4, 2, 6, 5][sum - 1]  // 木三、金四、水二、火六、土五

        // ── 五、安紫微星 ──
        // 局数除日数，商数宫前走；若见数无余，便要起虎口；日数小于局，还直宫中守。
        var offset = 0
        while (input.lunarDay + offset) % fiveElements != 0 { offset += 1 }
        var quotient = (input.lunarDay + offset) / fiveElements
        quotient %= 12
        var ziweiIndex = quotient - 1
        if offset % 2 == 0 {
            ziweiIndex += offset
        } else {
            ziweiIndex -= offset
        }
        ziweiIndex = fixIndex(ziweiIndex)

        // 天府星与紫微星相对
        let tianfuIndex = fixIndex(12 - ziweiIndex)

        // ── 六、安十四主星 ──
        var starPalaces = [Int](repeating: -1, count: 14)
        for (i, star) in ZiweiConst.ziweiGroup.enumerated() where star != nil {
            starPalaces[star!] = fixIndex(ziweiIndex - i)
        }
        for (i, star) in ZiweiConst.tianfuGroup.enumerated() where star != nil {
            starPalaces[star!] = fixIndex(tianfuIndex + i)
        }

        // ── 七、四化 ──
        let fourTransformations = ZiweiConst.fourTransformations[yearStem]

        // ── 八、十二宫排布 ──
        // 宫名由命宫起，顺时针依次为：命宫、父母、福德、田宅、官禄、仆役、迁移、疾厄、财帛、子女、夫妻、兄弟
        var palaceNames = [String](repeating: "", count: 12)
        for i in 0..<12 { palaceNames[i] = ZiweiConst.palaceNames[fixIndex(i - soulIndex)] }

        var isEmptyPalace = [Bool](repeating: true, count: 12)
        for s in starPalaces where s >= 0 { isEmptyPalace[s] = false }
        var borrowedFrom = [Int](repeating: -1, count: 12)
        for i in 0..<12 where isEmptyPalace[i] { borrowedFrom[i] = fixIndex(i + 6) }

        // ── 九、起大限 ──
        // 阳男阴女顺行、阴男阳女逆行；每宫十年，起限岁数由五行局决定
        let isDecadalForward = (yearBranch % 2 == 0) == !input.isFemale
        var decadalStart = [Int](repeating: -1, count: 12)
        var decadalStem = [Int](repeating: -1, count: 12)
        var decadalBranch = [Int](repeating: -1, count: 12)
        for i in 0..<12 {
            let idx = isDecadalForward ? fixIndex(soulIndex + i) : fixIndex(soulIndex - i)
            decadalStart[idx] = fiveElements + 10 * i
            decadalStem[idx] = fixIndex(tigerStem + idx, 10)
            decadalBranch[idx] = fixIndex(idx + 2, 12)
        }

        // ── 十、辅星、煞星 ──
        var misc = [Int](repeating: -1, count: ZiweiConst.miscStars.count)
        let luIndex = ZiweiConst.luIndexByStem[yearStem]
        let kuiYue = ZiweiConst.kuiYueByStem[yearStem]
        let huoLing = ZiweiConst.huoLingByBranch[yearBranch]
        let zuoYouMonth = monthIndex + 1
        let hongluan = fixIndex(1 - yearBranch)

        misc[0] = fixIndex(2 + (zuoYouMonth - 1))            // 左辅：辰宫起正月顺行
        misc[1] = fixIndex(8 - (zuoYouMonth - 1))            // 右弼：戌宫起正月逆行
        misc[2] = fixIndex(8 - input.hourBranch)             // 文昌：戌宫起子时逆行
        misc[3] = fixIndex(2 + input.hourBranch)             // 文曲：辰宫起子时顺行
        misc[4] = kuiYue.kui                                 // 天魁
        misc[5] = kuiYue.yue                                 // 天钺
        misc[6] = luIndex                                    // 禄存
        misc[7] = ZiweiConst.maIndexByBranch[yearBranch]     // 天马
        misc[8] = fixIndex(luIndex + 1)                      // 擎羊：禄前一位
        misc[9] = fixIndex(luIndex - 1)                      // 陀罗：禄后一位
        misc[10] = fixIndex(huoLing.huo + input.hourBranch)  // 火星
        misc[11] = fixIndex(huoLing.ling + input.hourBranch) // 铃星
        misc[12] = fixIndex(9 - input.hourBranch)            // 地空：亥宫起子时逆行
        misc[13] = fixIndex(9 + input.hourBranch)            // 地劫：亥宫起子时顺行
        misc[14] = hongluan                                  // 红鸾：卯宫起子年逆行
        misc[15] = fixIndex(hongluan + 6)                    // 天喜：红鸾对宫

        return ZiweiChart(
            yearStem: yearStem,
            yearBranch: yearBranch,
            monthIndex: monthIndex,
            soulIndex: soulIndex,
            bodyIndex: bodyIndex,
            soulStem: soulStem,
            soulBranch: soulBranch,
            fiveElements: fiveElements,
            ziweiIndex: ziweiIndex,
            tianfuIndex: tianfuIndex,
            starPalaces: starPalaces,
            fourTransformations: fourTransformations,
            palaceNames: palaceNames,
            bodyPalaceIndex: bodyIndex,
            isEmptyPalace: isEmptyPalace,
            borrowedFrom: borrowedFrom,
            decadalStart: decadalStart,
            decadalStem: decadalStem,
            decadalBranch: decadalBranch,
            miscStarPalace: misc,
            isDecadalForward: isDecadalForward,
            isFemale: input.isFemale
        )
    }
}
