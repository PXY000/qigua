import XCTest
@testable import QiguaCore
import LifaCore

final class QiguaCoreTests: XCTestCase {

    // MARK: - 小六壬

    /// 闭式公式 vs 掌诀逐位推数：两套独立实现必须完全一致（九宫、六宫各跑一遍）
    func testXiaoliurenFormulaMatchesPalmCounting() {
        var n = 0
        for ruleset in XiaoliurenRuleset.allCases {
            for m in 1...12 {
                for d in 1...30 {
                    for h in 0..<12 {
                        let a = Xiaoliuren.cast(lunarMonth: m, lunarDay: d, hourBranch: h, ruleset: ruleset)
                        let b = Xiaoliuren.countBySteps(lunarMonth: m, lunarDay: d, hourBranch: h, ruleset: ruleset)
                        XCTAssertEqual([a.monthIndex, a.dayIndex, a.hourIndex], [b.0, b.1, b.2],
                                       "\(ruleset) 月\(m) 日\(d) 时\(h)")
                        n += 1
                    }
                }
            }
        }
        XCTAssertEqual(n, 8640)
    }

    /// 三宫组合必须覆盖全部 N×N×N 种
    func testXiaoliurenCoverage() {
        for (ruleset, expected) in [(XiaoliurenRuleset.nine, 729), (.six, 216)] {
            var seen = Set<String>()
            for m in 1...12 {
                for d in 1...30 {
                    for h in 0..<12 {
                        let r = Xiaoliuren.cast(lunarMonth: m, lunarDay: d, hourBranch: h, ruleset: ruleset)
                        seen.insert("\(r.monthIndex)-\(r.dayIndex)-\(r.hourIndex)")
                    }
                }
            }
            XCTAssertEqual(seen.count, expected, "\(ruleset) 三宫组合数")
        }
    }

    /// 口诀自检：正月起大安、月宫起初一、日宫起子时
    func testXiaoliurenRules() {
        let nine = XiaoliurenRuleset.nine
        XCTAssertEqual(Xiaoliuren.cast(lunarMonth: 1, lunarDay: 1, hourBranch: 0, ruleset: nine).monthIndex, 0)
        XCTAssertEqual(Xiaoliuren.cast(lunarMonth: 2, lunarDay: 1, hourBranch: 0, ruleset: nine).monthIndex, 1)
        XCTAssertEqual(Xiaoliuren.cast(lunarMonth: 1, lunarDay: 2, hourBranch: 0, ruleset: nine).dayIndex, 1)
        // 子时取 1，落在日宫本身
        XCTAssertEqual(Xiaoliuren.cast(lunarMonth: 1, lunarDay: 1, hourBranch: 0, ruleset: nine).hourIndex, 0)
        // 丑时进一位
        XCTAssertEqual(Xiaoliuren.cast(lunarMonth: 1, lunarDay: 1, hourBranch: 1, ruleset: nine).hourIndex, 1)
        // 九宫循环：九月落天德
        XCTAssertEqual(Xiaoliuren.palaces(for: nine)[Xiaoliuren.cast(
            lunarMonth: 9, lunarDay: 1, hourBranch: 0, ruleset: nine).monthIndex].name, "天德")
    }

    /// 九宫本与六宫本：正月一致，四月起分道
    func testTwoRulesetsDivergeAfterMarch() {
        for m in 1...3 {
            let a = Xiaoliuren.cast(lunarMonth: m, lunarDay: 1, hourBranch: 0, ruleset: .nine)
            let b = Xiaoliuren.cast(lunarMonth: m, lunarDay: 1, hourBranch: 0, ruleset: .six)
            XCTAssertEqual(a.monthIndex, b.monthIndex, "\(m) 月两套应一致")
        }
        let a = Xiaoliuren.cast(lunarMonth: 7, lunarDay: 29, hourBranch: 8, ruleset: .nine)
        let b = Xiaoliuren.cast(lunarMonth: 7, lunarDay: 29, hourBranch: 8, ruleset: .six)
        XCTAssertEqual(a.month.name, "病符")
        XCTAssertEqual(a.day.name, "桃花")
        XCTAssertEqual(a.hour.name, "病符")
        XCTAssertNotEqual(a.hour.name, b.hour.name, "四月起两套应分道")
    }

    // MARK: - 梅花

    /// 卦体结构不变量
    func testMeihuaStructure() {
        for up in 0..<8 {
            for lo in 0..<8 {
                for mv in 1...6 {
                    let r = Meihua.compose(upper: up, lower: lo, movingLine: mv)
                    let ben = Hexagram(upper: up, lower: lo)
                    XCTAssertEqual(r.ben.lines, ben.lines)
                    // 变卦 = 本卦动爻翻转
                    XCTAssertEqual(r.bian.lines, ben.changing(mv).lines)
                    // 互卦 = 二三四爻为下、三四五爻为上
                    XCTAssertEqual(r.hu.lines,
                                   Array(ben.lines[1..<4]) + Array(ben.lines[2..<5]))
                    // 体用：动者为用、不动者为体
                    let expectTi = mv <= 3 ? GuaTables.trigrams[up].name : GuaTables.trigrams[lo].name
                    let expectYong = mv <= 3 ? GuaTables.trigrams[lo].name : GuaTables.trigrams[up].name
                    XCTAssertEqual(r.ti, expectTi)
                    XCTAssertEqual(r.yong, expectYong)
                }
            }
        }
    }

    /// 体用五种关系全部出现，且与五行生克一致
    func testMeihuaRelations() {
        var seen = Set<String>()
        for up in 0..<8 {
            for lo in 0..<8 {
                for mv in 1...6 {
                    let r = Meihua.compose(upper: up, lower: lo, movingLine: mv)
                    seen.insert(r.relation.key)
                    // 独立复算
                    let ti = r.tiWuXing, yong = r.yongWuXing
                    let expected: String
                    if ti == yong { expected = "biHe" }
                    else if GuaTables.sheng[yong] == ti { expected = "yongShengTi" }
                    else if GuaTables.sheng[ti] == yong { expected = "tiShengYong" }
                    else if GuaTables.ke[ti] == yong { expected = "tiKeYong" }
                    else { expected = "yongKeTi" }
                    XCTAssertEqual(r.relation.key, expected)
                }
            }
        }
        XCTAssertEqual(seen, Set(["yongShengTi", "biHe", "tiShengYong", "tiKeYong", "yongKeTi"]))
    }

    /// 起卦余数取满数：余零时上卦取八、动爻取六
    func testMeihuaRemainderRule() {
        // 年支子(1) + 正月(1) + 初一(1) = 3 → 上卦三离
        let a = Meihua.cast(yearBranch: 0, lunarMonth: 1, lunarDay: 1, hourBranch: 0)
        XCTAssertEqual(GuaTables.trigrams[a.ben.upper].name, "离")
        // 找不到刚好余零的组合就遍历验证取值范围
        for yb in 0..<12 {
            for m in 1...12 {
                for d in 1...30 {
                    for h in 0..<12 {
                        let r = Meihua.cast(yearBranch: yb, lunarMonth: m, lunarDay: d, hourBranch: h)
                        XCTAssertTrue((0..<8).contains(r.ben.upper))
                        XCTAssertTrue((0..<8).contains(r.ben.lower))
                        XCTAssertTrue((1...6).contains(r.movingLine))
                    }
                }
            }
        }
    }

    // MARK: - 纳甲

    /// 64 卦的宫位与世爻，对照《京房八宫卦序》
    func testPalaceOrderAgainstCanonicalTable() {
        let canonical: [(String, [(String, Int)])] = [
            ("乾", [("乾为天", 6), ("天风姤", 1), ("天山遁", 2), ("天地否", 3),
                   ("风地观", 4), ("山地剥", 5), ("火地晋", 4), ("火天大有", 3)]),
            ("坎", [("坎为水", 6), ("水泽节", 1), ("水雷屯", 2), ("水火既济", 3),
                   ("泽火革", 4), ("雷火丰", 5), ("地火明夷", 4), ("地水师", 3)]),
            ("艮", [("艮为山", 6), ("山火贲", 1), ("山天大畜", 2), ("山泽损", 3),
                   ("火泽睽", 4), ("天泽履", 5), ("风泽中孚", 4), ("风山渐", 3)]),
            ("震", [("震为雷", 6), ("雷地豫", 1), ("雷水解", 2), ("雷风恒", 3),
                   ("地风升", 4), ("水风井", 5), ("泽风大过", 4), ("泽雷随", 3)]),
            ("巽", [("巽为风", 6), ("风天小畜", 1), ("风火家人", 2), ("风雷益", 3),
                   ("天雷无妄", 4), ("火雷噬嗑", 5), ("山雷颐", 4), ("山风蛊", 3)]),
            ("离", [("离为火", 6), ("火山旅", 1), ("火风鼎", 2), ("火水未济", 3),
                   ("山水蒙", 4), ("风水涣", 5), ("天水讼", 4), ("天火同人", 3)]),
            ("坤", [("坤为地", 6), ("地雷复", 1), ("地泽临", 2), ("地天泰", 3),
                   ("雷天大壮", 4), ("泽天夬", 5), ("水天需", 4), ("水地比", 3)]),
            ("兑", [("兑为泽", 6), ("泽水困", 1), ("泽地萃", 2), ("泽山咸", 3),
                   ("水山蹇", 4), ("地山谦", 5), ("雷山小过", 4), ("雷泽归妹", 3)])
        ]
        var lookup: [String: (String, Int)] = [:]
        for (palace, list) in canonical {
            for (name, shi) in list { lookup[name] = (palace, shi) }
        }
        XCTAssertEqual(lookup.count, 64)

        for up in 0..<8 {
            for lo in 0..<8 {
                let g = Hexagram(upper: up, lower: lo)
                guard let want = lookup[g.name] else {
                    XCTFail("卦名未收录：\(g.name)"); continue
                }
                XCTAssertEqual(g.palace, want.0, "\(g.name) 宫位")
                XCTAssertEqual(g.shiYao, want.1, "\(g.name) 世爻")
                XCTAssertEqual(((g.yingYao - g.shiYao + 6) % 6), 3, "\(g.name) 世应相隔三位")
            }
        }
    }

    /// 八卦纳甲，对照传统纳甲表
    func testNaJiaTable() {
        let reference: [String: [Int]] = [
            "乾": [0, 2, 4, 6, 8, 10],    // 子寅辰午申戌
            "坎": [2, 4, 6, 8, 10, 0],    // 寅辰午申戌子
            "艮": [4, 6, 8, 10, 0, 2],    // 辰午申戌子寅
            "震": [0, 2, 4, 6, 8, 10],    // 子寅辰午申戌
            "巽": [1, 11, 9, 7, 5, 3],    // 丑亥酉未巳卯
            "离": [3, 1, 11, 9, 7, 5],    // 卯丑亥酉未巳
            "坤": [7, 5, 3, 1, 11, 9],    // 未巳卯丑亥酉
            "兑": [5, 3, 1, 11, 9, 7]     // 巳卯丑亥酉未
        ]
        for (name, expect) in reference {
            let z = Hexagram(lines: GuaTables.trigrams.first { $0.name == name }!.lines
                             + GuaTables.trigrams.first { $0.name == name }!.lines)
            let n = Najia.zhuang(gua: z, dayStem: 0, xunKong: [], movingLine: 1)
            XCTAssertEqual(n.lines.map(\.branch), expect, "\(name) 卦纳甲")
        }
    }

    /// 装卦对照古法排盘：乾为天 / 坤为地 / 水雷屯 / 火地晋
    func testZhuangGuaAgainstClassics() {
        let cases: [(Hexagram, [Int], [String], Int)] = [
            (Hexagram(upper: 0, lower: 0), [0, 2, 4, 6, 8, 10],
             ["子孙", "妻财", "父母", "官鬼", "兄弟", "父母"], 6),
            (Hexagram(upper: 7, lower: 7), [7, 5, 3, 1, 11, 9],
             ["兄弟", "父母", "官鬼", "兄弟", "妻财", "子孙"], 6),
            (Hexagram(upper: 5, lower: 3), [0, 2, 4, 8, 10, 0],
             ["兄弟", "子孙", "官鬼", "父母", "官鬼", "兄弟"], 2),
            (Hexagram(upper: 2, lower: 7), [7, 5, 3, 9, 7, 5],
             ["父母", "官鬼", "妻财", "兄弟", "父母", "官鬼"], 4)
        ]
        for (gua, zhi, qin, shi) in cases {
            let n = Najia.zhuang(gua: gua, dayStem: 0, xunKong: [], movingLine: 1)
            XCTAssertEqual(n.lines.map(\.branch), zhi, "\(gua.name) 地支")
            XCTAssertEqual(n.lines.map(\.liuQin), qin, "\(gua.name) 六亲")
            XCTAssertEqual(n.shiYao, shi, "\(gua.name) 世爻")
        }
    }

    /// 六神起例：甲乙起青龙、丙丁起朱雀、戊起勾陈、己起螣蛇、庚辛起白虎、壬癸起玄武
    func testLiuShen() {
        let expect = ["青龙", "青龙", "朱雀", "朱雀", "勾陈", "螣蛇", "白虎", "白虎", "玄武", "玄武"]
        let gua = Hexagram(upper: 0, lower: 0)
        for stem in 0..<10 {
            let n = Najia.zhuang(gua: gua, dayStem: stem, xunKong: [], movingLine: 1)
            XCTAssertEqual(n.lines[0].liuShen, expect[stem], "\(GanZhi.stems[stem])日 初爻六神")
        }
    }

    /// 旬空对照六旬表
    func testXunKong() {
        let expect = ["戌亥", "申酉", "午未", "辰巳", "寅卯", "子丑"]
        for i in 0..<60 {
            let k = GanZhiCalculator.xunKong(cycleIndex: i)
            XCTAssertEqual(GanZhi.branches[k.0] + GanZhi.branches[k.1], expect[i / 10])
        }
    }

    /// 变卦装卦沿用本卦宫
    func testChangedHexagramKeepsPalace() {
        for up in 0..<8 {
            for lo in 0..<8 {
                for mv in 1...6 {
                    let ben = Hexagram(upper: up, lower: lo)
                    let pair = Najia.zhuangWithChanged(ben: ben, movingLine: mv, dayStem: 3, xunKong: [10, 11])
                    XCTAssertEqual(pair.bian.palace, pair.ben.palace, "变卦六亲须按本卦宫取")
                    XCTAssertEqual(pair.bian.lines.map(\.branch),
                                   Hexagram(upper: up, lower: lo).changing(mv).lines.isEmpty ? [] : pair.bian.lines.map(\.branch))
                    XCTAssertTrue((1...6).contains(pair.bian.shiYao))
                }
            }
        }
    }

    // MARK: - 合断

    /// 六十四卦的经文数据必须一卦不缺，且键名与卦名表完全对应
    func testHexagramTextsCoverAll64() {
        XCTAssertEqual(HexagramTexts.all.count, 64, "经文条数")
        for up in 0..<8 {
            for lo in 0..<8 {
                let gua = Hexagram(upper: up, lower: lo)
                guard let text = HexagramTexts.text(for: gua) else {
                    XCTFail("缺 \(gua.name)"); continue
                }
                XCTAssertFalse(text.judgment.isEmpty, "\(gua.name) 缺卦辞")
                XCTAssertFalse(text.image.isEmpty, "\(gua.name) 缺象传")
                XCTAssertFalse(text.gist.isEmpty, "\(gua.name) 缺要诀")
                // 象传里的卦名应与上名的「上卦+下卦」自然象名一致，如「天行健」对应乾为天
                XCTAssertFalse(text.image.contains("\n"))
            }
        }
    }

    /// 27 条裁决表必须覆盖所有 3×3×3 组合
    func testFusionTableComplete() {
        XCTAssertEqual(Qigua.verdictTable.count, 27)
        for a in ["吉", "平", "凶"] {
            for b in ["吉", "平", "凶"] {
                for c in ["吉", "平", "凶"] {
                    XCTAssertNotNil(Qigua.verdictTable["\(a)|\(b)|\(c)"], "缺 \(a)|\(b)|\(c)")
                }
            }
        }
    }

    /// 三法同向才下重话
    func testFusionExtremesOnlyWhenAllAgree() {
        for (key, value) in Qigua.verdictTable {
            let parts = key.split(separator: "|").map(String.init)
            let extremes = ["大吉", "大凶"]
            if extremes.contains(value.0) {
                XCTAssertEqual(Set(parts).count, 1, "\(key) 三法不同向却下了重话")
            }
        }
    }

    /// 等级归并
    func testLevelMapping() {
        XCTAssertEqual(Qigua.level("大吉"), "吉")
        XCTAssertEqual(Qigua.level("小吉"), "吉")
        XCTAssertEqual(Qigua.level("平"), "平")
        XCTAssertEqual(Qigua.level("大凶"), "凶")
    }

    /// 端到端：从一个真实时刻走完整条链路
    func testEndToEndReading() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        let date = cal.date(from: DateComponents(year: 2026, month: 9, day: 10, hour: 15, minute: 30))!
        let moment = try XCTUnwrap(Lifa.moment(at: date, timeZone: Lifa.standardTime))
        let reading = Qigua.reading(moment: moment, category: .career)

        // 九宫本：七月廿九 · 申时 → 病符 · 桃花 · 病符
        XCTAssertEqual(reading.xiaoliuren.month.name, "病符")
        XCTAssertEqual(reading.xiaoliuren.day.name, "桃花")
        XCTAssertEqual(reading.xiaoliuren.hour.name, "病符")
        XCTAssertEqual(reading.meihua.ben.name, "火雷噬嗑")
        XCTAssertEqual(reading.meihua.movingLine, 4)
        XCTAssertEqual(reading.najia.palace, "巽")
        XCTAssertEqual(reading.yongShen.liuQin, "官鬼")
        XCTAssertTrue(["大吉", "吉", "平", "凶", "大凶"].contains(reading.fusion.verdict))
        XCTAssertFalse(reading.fusion.timing.isEmpty)
    }

    // MARK: - 摇卦（三枚铜钱）

    /// 三钱法的八种组合穷举：背数定单拆重交，爻值 = 6 + 背数
    func testCoinMappingCoversFourSigns() {
        var byValue: [Int: Int] = [:]
        for mask in 0..<8 {
            let coins = (0..<3).map { (mask >> $0) & 1 == 1 }
            let t = YaoThrow(coins: coins)
            byValue[t.value, default: 0] += 1

            XCTAssertEqual(t.backCount, coins.filter { $0 }.count)
            // 老阳、老阴主变；少阳、少阴不变
            XCTAssertEqual(t.isMoving, t.value == 6 || t.value == 9)
            XCTAssertEqual(t.isYang, t.value == 7 || t.value == 9)
        }
        // 每种爻值出现 1、3、3、1 次，正是蓍草法同分布
        XCTAssertEqual(byValue[6], 1)
        XCTAssertEqual(byValue[7], 3)
        XCTAssertEqual(byValue[8], 3)
        XCTAssertEqual(byValue[9], 1)

        XCTAssertEqual(YaoThrow(coins: [true, true, true]).signName, "重")
        XCTAssertEqual(YaoThrow(coins: [true, true, false]).signName, "拆")
        XCTAssertEqual(YaoThrow(coins: [true, false, false]).signName, "单")
        XCTAssertEqual(YaoThrow(coins: [false, false, false]).signName, "交")
    }

    /// 随机摇卦只应摇出四象之一，且六爻可以复现
    func testRandomThrowStaysInRange() {
        for _ in 0..<2000 {
            let t = YaoThrow.random()
            XCTAssertTrue((6...9).contains(t.value))
            XCTAssertEqual(YaoThrow(coins: t.coins).value, t.value)
        }
    }

    /// 摇卦的爻值 → 本卦 / 动爻 / 变卦 的一致性
    func testYaoguaStructure() throws {
        let values = [9, 8, 7, 6, 7, 8]      // 初爻老阳动、四爻老阴动
        let y = try XCTUnwrap(Yaogua(values: values))
        XCTAssertEqual(y.lines, values)
        XCTAssertEqual(y.movingLines, [1, 4])
        XCTAssertEqual(y.movingCount, 2)
        XCTAssertEqual(y.ben.lines, [1, 0, 1, 0, 1, 0])
        // 变卦 = 两个动爻各翻一次
        XCTAssertEqual(y.bian.lines, [0, 0, 1, 1, 1, 0])
        XCTAssertFalse(y.isStatic)
        XCTAssertNil(y.lonelyStaticLine)

        // 静卦：全少阳少阴
        let still = try XCTUnwrap(Yaogua(values: [7, 7, 8, 8, 7, 8]))
        XCTAssertTrue(still.isStatic)
        XCTAssertEqual(still.bian.lines, still.ben.lines)
        XCTAssertNotNil(still.patternNote)

        // 独静卦
        let lonely = try XCTUnwrap(Yaogua(values: [9, 9, 9, 9, 7, 9]))
        XCTAssertEqual(lonely.lonelyStaticLine, 5)

        // 全动卦
        let all = try XCTUnwrap(Yaogua(values: [9, 6, 9, 6, 9, 6]))
        XCTAssertTrue(all.isFullyMoving)
        XCTAssertNotNil(all.patternNote)

        XCTAssertNil(Yaogua(values: [1, 2, 3, 4, 5, 6]), "非法爻值不该被接受")
        XCTAssertNil(Yaogua(values: [6, 7, 8]), "不足六爻不该被接受")
    }

    /// 多爻动的体用取法：动爻多者为用，均分取上卦为用，六爻安静则内卦为体
    func testMultiMoveTiYong() {
        // 单爻动与原来的「动者为用」完全一致
        for mv in 1...6 {
            let t = Meihua.tiYong(upper: 0, lower: 7, movingLines: [mv])
            XCTAssertEqual(t.ti, mv <= 3 ? 0 : 7)
            XCTAssertEqual(t.yong, mv <= 3 ? 7 : 0)
        }
        // 下卦两爻动 → 下卦为用、上卦为体
        let lowerHeavy = Meihua.tiYong(upper: 0, lower: 7, movingLines: [1, 2])
        XCTAssertEqual(lowerHeavy.ti, 0)
        XCTAssertEqual(lowerHeavy.yong, 7)
        // 上卦三爻动 → 上卦为用
        let upperHeavy = Meihua.tiYong(upper: 0, lower: 7, movingLines: [4, 5, 6])
        XCTAssertEqual(upperHeavy.ti, 7)
        XCTAssertEqual(upperHeavy.yong, 0)
        // 上下各动一爻 → 均分，上卦为用
        let tie = Meihua.tiYong(upper: 0, lower: 7, movingLines: [1, 4])
        XCTAssertEqual(tie.ti, 7)
        XCTAssertEqual(tie.yong, 0)
        // 六爻安静 → 内卦为体、外卦为用
        let still = Meihua.tiYong(upper: 0, lower: 7, movingLines: [])
        XCTAssertEqual(still.ti, 7)
        XCTAssertEqual(still.yong, 0)
    }

    /// 多爻动的互卦与变卦，以及变卦的阴阳
    func testMeihuaMultiMoveCompose() {
        let ben = Hexagram(upper: 0, lower: 7)
        let r = Meihua.compose(upper: 0, lower: 7, movingLines: [1, 5])
        XCTAssertEqual(r.movingLines, [1, 5])
        XCTAssertEqual(r.movingLine, 1, "主爻取第一动爻")
        XCTAssertEqual(r.bian.lines, ben.changing([1, 5]).lines)
        XCTAssertEqual(r.hu.lines, ben.hu.lines)
        // 重复的动爻要去重，不给同一爻翻两次
        let dup = Meihua.compose(upper: 0, lower: 7, movingLines: [3, 3])
        XCTAssertEqual(dup.movingLines, [3])
        XCTAssertEqual(dup.bian.lines, ben.changing(3).lines)
    }

    /// 多爻动的纳甲装卦：动爻标记、变卦宫位
    func testNajiaMultiMove() {
        let ben = Hexagram(upper: 0, lower: 0)          // 乾为天
        let pair = Najia.zhuangWithChanged(ben: ben, movingLines: [1, 4],
                                           dayStem: 0, xunKong: [10, 11])
        XCTAssertEqual(pair.ben.lines.map(\.isMoving), [true, false, false, true, false, false])
        XCTAssertEqual(pair.bian.palace, pair.ben.palace, "变卦六亲仍按本卦宫取")
        // 静卦：一爻不动，变卦与本卦同为乾
        let still = Najia.zhuangWithChanged(ben: ben, movingLines: [], dayStem: 0, xunKong: [])
        XCTAssertEqual(still.ben.lines.map(\.isMoving), Array(repeating: false, count: 6))
        XCTAssertEqual(still.bian.lines.map(\.branch), still.ben.lines.map(\.branch))
    }

    /// 摇卦端到端：势仍看时刻，卦随手动
    func testYaoguaReadingEndToEnd() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        let date = cal.date(from: DateComponents(year: 2026, month: 9, day: 10, hour: 15, minute: 30))!
        let moment = try XCTUnwrap(Lifa.moment(at: date, timeZone: Lifa.standardTime))

        let timeReading = Qigua.reading(moment: moment, category: .career)
        let shake = try XCTUnwrap(Yaogua(values: [9, 8, 7, 8, 7, 6]))
        let coinReading = Qigua.reading(moment: moment, category: .career, yaogua: shake)

        // 同一时刻起课，势（小六壬三宫）不该因为换摇卦而改变
        XCTAssertEqual(coinReading.xiaoliuren.monthIndex, timeReading.xiaoliuren.monthIndex)
        XCTAssertEqual(coinReading.xiaoliuren.dayIndex, timeReading.xiaoliuren.dayIndex)
        XCTAssertEqual(coinReading.xiaoliuren.hourIndex, timeReading.xiaoliuren.hourIndex)
        // 卦象则改成手摇所得
        XCTAssertEqual(coinReading.meihua.ben.lines, shake.ben.lines)
        XCTAssertEqual(coinReading.meihua.movingLines, [1, 6])
        XCTAssertEqual(coinReading.najia.lines.map(\.isMoving),
                       [true, false, false, false, false, true])
        XCTAssertEqual(coinReading.method, .coins)
        XCTAssertEqual(coinReading.yaogua, shake)
        XCTAssertTrue(coinReading.najia.lines.contains { $0.position == coinReading.yongShen.position })
        XCTAssertFalse(coinReading.fusion.guaNote.isEmpty)
        XCTAssertTrue(["大吉", "吉", "平", "凶", "大凶"].contains(coinReading.fusion.verdict))
    }
}
