import XCTest
@testable import ZiweiCore

final class ZiweiCoreTests: XCTestCase {

    /// 基准用例：1990 年农历五月廿三 · 午时 · 女
    /// 期望值取自 iztro 排盘结果（庚午年）
    func testKnownChart() {
        let chart = ZiweiEngine.chart(ZiweiInput(
            lunarYear: 1990, lunarMonth: 5, lunarDay: 23,
            hourBranch: 6, isFemale: true
        ))

        XCTAssertEqual(chart.yearStem, 6)            // 庚
        XCTAssertEqual(chart.yearBranch, 6)          // 午
        XCTAssertEqual(chart.soulIndex, 10)          // 命宫在子宫
        XCTAssertEqual(chart.bodyIndex, 10)          // 身宫同在子宫
        XCTAssertEqual(chart.soulStem, 4)            // 戊
        XCTAssertEqual(chart.soulBranch, 0)          // 子
        XCTAssertEqual(chart.fiveElements, 6)        // 火六局
        XCTAssertEqual(chart.ziweiIndex, 2)          // 紫微在辰
        XCTAssertEqual(chart.tianfuIndex, 10)        // 天府在子
        XCTAssertEqual(chart.fourTransformations, [2, 3, 7, 4])   // 太阳禄·武曲权·太阴科·天同忌

        let expected: [Int] = [2, 1, 11, 10, 9, 6, 10, 11, 0, 1, 2, 3, 4, 8]
        XCTAssertEqual(chart.starPalaces, expected)

        XCTAssertEqual(chart.palaceName(at: 10), "命宫")
        XCTAssertEqual(chart.palaceName(at: 11), "父母")
        XCTAssertEqual(chart.palaceName(at: 0), "福德")
        XCTAssertEqual(chart.majorStars(at: 10).sorted(), ["天府", "武曲"])
        XCTAssertEqual(chart.decadalStartAge(at: 10), 6)   // 火六局起 6 岁
    }

    /// 第二层基准用例：同上命盘（数据取自 iztro 基准文件）
    func testSecondLayerKnownChart() {
        let chart = ZiweiEngine.chart(ZiweiInput(
            lunarYear: 1990, lunarMonth: 5, lunarDay: 23,
            hourBranch: 6, isFemale: true
        ))

        // 十二宫名：由命宫起顺时针排布
        XCTAssertEqual(chart.palaceNames, [
            "福德", "田宅", "官禄", "仆役", "迁移", "疾厄",
            "财帛", "子女", "夫妻", "兄弟", "命宫", "父母"
        ])

        XCTAssertEqual(chart.bodyPalaceIndex, 10)

        // 空宫：未宫（5）与酉宫（7）无主星，借对宫
        XCTAssertEqual(chart.isEmptyPalace, [
            false, false, false, false, false, true, false, true, false, false, false, false
        ])
        XCTAssertEqual(chart.borrowedFrom[5], 11)
        XCTAssertEqual(chart.borrowedFrom[7], 1)

        // 大限：火六局起 6 岁，阳女逆行
        XCTAssertFalse(chart.isDecadalForward)
        XCTAssertEqual(chart.decadalStart, [106, 96, 86, 76, 66, 56, 46, 36, 26, 16, 6, 116])
        XCTAssertEqual(chart.decadalStem, [4, 5, 6, 7, 8, 9, 0, 1, 2, 3, 4, 5])
        XCTAssertEqual(chart.decadalBranch, [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 0, 1])

        // 十六颗辅煞星
        XCTAssertEqual(chart.miscStarPalace, [6, 4, 2, 8, 11, 5, 6, 6, 7, 5, 5, 7, 3, 3, 7, 1])
        XCTAssertEqual(Set(chart.miscStars(at: 6)), Set(["左辅", "禄存", "天马"]))
        XCTAssertEqual(Set(chart.miscStars(at: 5)), Set(["天钺", "陀罗", "火星"]))
    }

    /// 大限方向：阳男阴女顺行、阴男阳女逆行（按年支阴阳，不是年干）
    func testDecadalDirection() {
        func forward(year: Int, female: Bool) -> Bool {
            ZiweiEngine.chart(ZiweiInput(
                lunarYear: year, lunarMonth: 1, lunarDay: 1,
                hourBranch: 0, isFemale: female
            )).isDecadalForward
        }
        XCTAssertTrue(forward(year: 1984, female: false))    // 甲子年·子为阳支·男 → 顺
        XCTAssertFalse(forward(year: 1984, female: true))    // 阳女 → 逆
        XCTAssertFalse(forward(year: 1985, female: false))   // 乙丑年·丑为阴支·男 → 逆
        XCTAssertTrue(forward(year: 1985, female: true))     // 阴女 → 顺
    }

    /// 十六颗辅煞星各自能落到的宫位数，必须与规则决定的上限一致：
    /// 按月、按时辰起的两组各能落遍十二宫；按年干、年支起的则受六十甲子本身的取值范围限制
    func testMiscStarCoverage() {
        let expectedReach = [
            12, 12,   // 左辅 右弼（按月）→ 十二宫
            12, 12,   // 文昌 文曲（按时辰）→ 十二宫
            5, 5,     // 天魁 天钺（按年干，只有五组取值）
            8, 4,     // 禄存（年干八种取值）· 天马（只落四马地）
            8, 8,     // 擎羊 陀罗（随禄存）
            12, 12,   // 火星 铃星（年支三合组 + 十二时辰）
            12, 12,   // 地空 地劫（按时辰）
            12, 12    // 红鸾 天喜（按年支）
        ]
        var seen = Array(repeating: Set<Int>(), count: ZiweiConst.miscStars.count)
        for y in 1984...1995 {   // 十二年覆盖全部十二地支
            for m in 1...12 {
                for d in [1, 10, 20, 30] {
                    for h in 0..<12 {
                        let c = ZiweiEngine.chart(ZiweiInput(
                            lunarYear: y, lunarMonth: m, lunarDay: d,
                            hourBranch: h, isFemale: false
                        ))
                        for i in 0..<c.miscStarPalace.count {
                            XCTAssertTrue((0..<12).contains(c.miscStarPalace[i]))
                            seen[i].insert(c.miscStarPalace[i])
                        }
                    }
                }
            }
        }
        for i in 0..<seen.count {
            XCTAssertEqual(seen[i].count, expectedReach[i],
                           "\(ZiweiConst.miscStars[i]) 可落宫位数应为 \(expectedReach[i])")
        }
    }

    /// 命宫、身宫口诀自检：寅起正月，顺数至生月，逆数生时为命宫、顺数生时为身宫
    func testSoulBodyRule() {
        // 正月子时：命身同宫在寅
        let a = ZiweiEngine.chart(ZiweiInput(lunarYear: 2000, lunarMonth: 1, lunarDay: 1, hourBranch: 0, isFemale: false))
        XCTAssertEqual(a.soulIndex, 0)
        XCTAssertEqual(a.bodyIndex, 0)

        // 正月丑时：命宫退一位到丑，身宫进一位到卯
        let b = ZiweiEngine.chart(ZiweiInput(lunarYear: 2000, lunarMonth: 1, lunarDay: 1, hourBranch: 1, isFemale: false))
        XCTAssertEqual(b.soulIndex, 11)
        XCTAssertEqual(b.bodyIndex, 1)

        // 五月午时：命宫由午逆数到子，身宫由午顺数到子
        let c = ZiweiEngine.chart(ZiweiInput(lunarYear: 2000, lunarMonth: 5, lunarDay: 1, hourBranch: 6, isFemale: false))
        XCTAssertEqual(c.soulIndex, 10)
        XCTAssertEqual(c.bodyIndex, 10)
    }

    /// 五行局自检：两两分支无遗漏，取值只能是 2/3/4/5/6
    func testFiveElementsCoverage() {
        var seen = Set<Int>()
        for m in 1...12 {
            for h in 0..<12 {
                for y in [1984, 1985, 1986, 1987, 1988] {
                    let c = ZiweiEngine.chart(ZiweiInput(lunarYear: y, lunarMonth: m, lunarDay: 1, hourBranch: h, isFemale: false))
                    seen.insert(c.fiveElements)
                    XCTAssertTrue([2, 3, 4, 5, 6].contains(c.fiveElements))
                }
            }
        }
        XCTAssertEqual(seen, Set([2, 3, 4, 5, 6]), "五种局应全部出现")
    }

    /// 主星布阵只由「紫微落宫」决定，且必然占满 8、10 或 12 个宫
    func testStarsAreDistinct() {
        var checked = 0
        var patternByZiwei: [Int: [Int]] = [:]
        for y in 1990...1999 {
            for m in 1...12 {
                for d in 1...30 {
                    for h in 0..<12 {
                        let c = ZiweiEngine.chart(ZiweiInput(lunarYear: y, lunarMonth: m, lunarDay: d, hourBranch: h, isFemale: false))
                        XCTAssertTrue(c.starPalaces.allSatisfy { $0 >= 0 && $0 < 12 })
                        let occupied = Set(c.starPalaces).count
                        XCTAssertTrue([8, 10, 12].contains(occupied), "主星占据宫数应为 8/10/12，实际 \(occupied)")
                        if let prev = patternByZiwei[c.ziweiIndex] {
                            XCTAssertEqual(prev, c.starPalaces, "紫微落宫相同则星阵必须完全相同")
                        } else {
                            patternByZiwei[c.ziweiIndex] = c.starPalaces
                        }
                        checked += 1
                    }
                }
            }
        }
        XCTAssertGreaterThan(checked, 40000)
        XCTAssertEqual(patternByZiwei.count, 12, "紫微十二种落宫应全部出现")
    }

    // MARK: - 流年层

    /// 基准用例：1990 年农历五月廿三 · 午时 · 女（火六局，6 岁起限，阳女逆行）
    /// 2026 年为丙午年，虚岁 37，大限 36–45 落在酉宫；流年命宫在午宫
    func testAnnualKnownChart() {
        let chart = ZiweiEngine.chart(ZiweiInput(
            lunarYear: 1990, lunarMonth: 5, lunarDay: 23,
            hourBranch: 6, isFemale: true
        ))
        let annual = ZiweiEngine.annual(chart, birthLunarYear: 1990, year: 2026)

        XCTAssertEqual(annual.yearName, "丙午")
        XCTAssertEqual(annual.xuSui, 37)
        XCTAssertEqual(annual.decadalIndex, 7)              // 酉宫
        XCTAssertEqual(annual.decadalStart, 36)
        XCTAssertEqual(annual.soulIndex, 4)                 // 午宫
        XCTAssertEqual(annual.palaceName(at: 4), "命宫")
        XCTAssertEqual(annual.fourTransformations, [4, 1, 14, 5])   // 丙：天同禄·天机权·文昌科·廉贞忌
    }

    /// 流年命宫只由流年地支决定：十二年走遍十二宫，且与年支同宫
    func testAnnualSoulIndexFollowsBranch() {
        let chart = ZiweiEngine.chart(ZiweiInput(
            lunarYear: 1990, lunarMonth: 5, lunarDay: 23,
            hourBranch: 6, isFemale: true
        ))
        var seen = Set<Int>()
        for year in 1990..<2002 {
            let annual = ZiweiEngine.annual(chart, birthLunarYear: 1990, year: year)
            let branch = ZiweiEngine.fixIndex(year - 4, 12)
            XCTAssertEqual(ZiweiEngine.fixIndex(annual.soulIndex + 2, 12), branch,
                           "流年命宫应落在流年地支之宫")
            seen.insert(annual.soulIndex)
        }
        XCTAssertEqual(seen.count, 12)
    }

    /// 大限只随虚岁推移：每过十年换一宫，且一岁之内不变
    func testDecadalAdvancesEveryTenYears() {
        let chart = ZiweiEngine.chart(ZiweiInput(
            lunarYear: 1990, lunarMonth: 5, lunarDay: 23,
            hourBranch: 6, isFemale: true
        ))
        var path: [Int] = []
        for year in 1995...2100 {
            let annual = ZiweiEngine.annual(chart, birthLunarYear: 1990, year: year)
            XCTAssertGreaterThanOrEqual(annual.decadalIndex, 0, "虚岁 \(annual.xuSui) 应落在大限之内")
            XCTAssertGreaterThanOrEqual(annual.xuSui, annual.decadalStart)
            XCTAssertLessThan(annual.xuSui, annual.decadalStart + 10)
            if path.last != annual.decadalIndex { path.append(annual.decadalIndex) }
        }
        // 同一宫的相邻年份合并后，每一段恰好十年
        XCTAssertEqual(path.count, 11, "6 岁起限，到 116 岁共 11 段大限")
        XCTAssertEqual(Set(path).count, 11)
    }

    /// 大限方向：阳男阴女顺行（宫位索引递增），阴男阳女逆行
    func testDecadalDirectionMatchesChart() {
        for (year, female) in [(1984, false), (1984, true), (1985, false), (1985, true)] {
            let chart = ZiweiEngine.chart(ZiweiInput(
                lunarYear: year, lunarMonth: 1, lunarDay: 1,
                hourBranch: 0, isFemale: female
            ))
            let firstStart = chart.fiveElements
            for i in 0..<12 {
                // 虚岁 = 起限岁数 + 10 × 段序，反过来推目标年份
                let targetYear = year + (firstStart - 1) + i * 10
                let annual = ZiweiEngine.annual(chart, birthLunarYear: year, year: targetYear)
                let expected = chart.isDecadalForward
                    ? ZiweiEngine.fixIndex(chart.soulIndex + i)
                    : ZiweiEngine.fixIndex(chart.soulIndex - i)
                XCTAssertEqual(annual.decadalIndex, expected,
                               "\(year) 年 \(female ? "女" : "男")：第 \(i + 1) 段大限方向应\(chart.isDecadalForward ? "顺" : "逆")")
            }
        }
    }
}
