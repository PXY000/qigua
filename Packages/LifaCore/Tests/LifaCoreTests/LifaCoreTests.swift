import XCTest
@testable import LifaCore

final class LifaCoreTests: XCTestCase {

    /// 固定东八区。不用 Asia/Shanghai —— 它在 1941、1945、1986–1991 夏天会返回 UTC+9
    private let zone = Lifa.standardTime

    private func moment(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ mi: Int = 30) -> LifaMoment {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let date = cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: mi))!
        return Lifa.moment(at: date, timeZone: zone)!
    }

    /// 解析北京时间的参考时刻
    private func beijing(_ s: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = zone
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f.date(from: s)!
    }

    // MARK: 农历

    func testSpringFestival() {
        let anchors: [Int: (Int, Int)] = [
            2017: (1, 28), 2018: (2, 16), 2019: (2, 5), 2020: (1, 25), 2021: (2, 12),
            2022: (2, 1), 2023: (1, 22), 2024: (2, 10), 2025: (1, 29), 2026: (2, 17),
            2027: (2, 6), 2028: (1, 26), 2029: (2, 13), 2030: (2, 3)
        ]
        for (y, md) in anchors {
            let l = LunarCalendar.solarToLunar(year: y, month: md.0, day: md.1)!
            XCTAssertEqual(l.month, 1, "\(y) 春节月份")
            XCTAssertEqual(l.day, 1, "\(y) 春节日")
            XCTAssertFalse(l.isLeapMonth)
        }
    }

    func testLeapMonths() {
        let leaps: [Int: Int] = [2014: 9, 2017: 6, 2020: 4, 2023: 2, 2025: 6, 2028: 5, 2031: 3, 2033: 11]
        for (y, m) in leaps {
            XCTAssertEqual(LunarTable.leapMonth(y), m, "\(y) 年闰月")
        }
    }

    /// 1900–2100 每一天都能转成合法农历，并能往返还原
    func testLunarRoundTrip() {
        let start = JulianDay.number(year: 1900, month: 2, day: 1)
        let end = JulianDay.number(year: 2100, month: 12, day: 31)
        var n = 0
        for jd in start...end {
            let c = JulianDay.civil(from: jd)
            let l = LunarCalendar.solarToLunar(year: c.year, month: c.month, day: c.day)!
            XCTAssertTrue((1...12).contains(l.month))
            XCTAssertTrue((1...30).contains(l.day))
            let back = LunarCalendar.lunarToSolar(l)!
            XCTAssertEqual([back.year, back.month, back.day], [c.year, c.month, c.day],
                           "往返不一致 \(c.year)-\(c.month)-\(c.day)")
            n += 1
        }
        XCTAssertEqual(n, 73_383)
    }

    // MARK: 干支

    func testDayPillarAnchors() {
        XCTAssertEqual(GanZhiCalculator.dayPillar(year: 1949, month: 10, day: 1).name, "甲子")
        XCTAssertEqual(GanZhiCalculator.dayPillar(year: 2000, month: 1, day: 1).name, "戊午")
        XCTAssertEqual(GanZhiCalculator.dayPillar(year: 1900, month: 1, day: 1).name, "甲戌")
    }

    func testXunKong() {
        let expected = ["戌亥", "申酉", "午未", "辰巳", "寅卯", "子丑"]
        for i in 0..<60 {
            let k = GanZhiCalculator.xunKong(cycleIndex: i)
            XCTAssertEqual(GanZhi.branches[k.0] + GanZhi.branches[k.1], expected[i / 10])
        }
    }

    func testHourBranch() {
        XCTAssertEqual(GanZhiCalculator.hourBranch(hour: 23), 0)
        XCTAssertEqual(GanZhiCalculator.hourBranch(hour: 0), 0)
        XCTAssertEqual(GanZhiCalculator.hourBranch(hour: 1), 1)
        XCTAssertEqual(GanZhiCalculator.hourBranch(hour: 2), 1)
        XCTAssertEqual(GanZhiCalculator.hourBranch(hour: 12), 6)
        XCTAssertEqual(GanZhiCalculator.hourBranch(hour: 22), 11)
    }

    // MARK: 节气

    /// 与公开的节气时刻对照（容差 ±10 分钟）
    func testSolarTermInstants() {
        let known: [(Int, SolarTerms.Index, String)] = [
            (2024, .lichun, "2024-02-04T16:26:53"),
            (2024, .qingming, "2024-04-04T15:02:03"),
            (2024, .dongzhi, "2024-12-21T17:20:20"),
            (2025, .lichun, "2025-02-03T22:10:13"),
            (2023, .lichun, "2023-02-04T10:42:21"),
            (2026, .lichun, "2026-02-04T04:01:51")
        ]
        for (y, idx, published) in known {
            let ms = SolarTerms.instant(year: y, index: idx)
            let pubMs = beijing(published).timeIntervalSince1970 * 1000
            let diffMinutes = (ms - pubMs) / 60_000
            XCTAssertLessThan(abs(diffMinutes), 10,
                              "\(y) \(idx.name) 偏差 \(diffMinutes) 分钟")
        }
    }

    /// 交节瞬间换月：节气前后一小时，月支必须不同
    func testMonthChangesAtTerm() {
        for y in stride(from: 1950, through: 2050, by: 7) {
            for idx in SolarTerms.Index.allCases where idx.isMonthBoundary {
                let ms = SolarTerms.instant(year: y, index: idx)
                let before = GanZhiCalculator.monthBranch(atEpochMillis: ms - 60_000, timeZone: zone)
                let after = GanZhiCalculator.monthBranch(atEpochMillis: ms + 60_000, timeZone: zone)
                XCTAssertNotEqual(before, after, "\(y) \(idx.name) 交节未换月")
            }
        }
    }

    /// 节气时刻对照基准实现（lunar-javascript），容差 ±5 分钟
    func testTermInstantsAgainstReference() {
        let refs: [(Int, SolarTerms.Index, String)] = [
            (1941, .qingming, "1941-04-05T12:24:55"),
            (1945, .lichun, "1945-02-04T12:19:22"),
            (1945, .qingming, "1945-04-05T11:51:46"),
            (1987, .bailu, "1987-09-08T12:24:07"),
            (2024, .lichun, "2024-02-04T16:27:07")
        ]
        for (y, idx, ref) in refs {
            let mine = SolarTerms.instant(year: y, index: idx)
            let refMs = beijing(ref).timeIntervalSince1970 * 1000
            let diff = (mine - refMs) / 60_000
            XCTAssertLessThan(abs(diff), 5, "\(y) \(idx.name) 偏差 \(diff) 分钟")
        }
    }

    /// 交节当天：交节时刻之后必须已经换月，之前不能换
    @MainActor
    func testTermBoundaryOnSameDay() {
        // 1945 年立春在 2 月 4 日 12:19
        let before = moment(1945, 2, 4, 12, 0)
        XCTAssertFalse(before.isAfterLichun)
        XCTAssertEqual(before.pillars.year.name, "甲申")

        let after = moment(1945, 2, 4, 12, 30)
        XCTAssertTrue(after.isAfterLichun)
        XCTAssertEqual(after.pillars.year.name, "乙酉")
        XCTAssertEqual(after.pillars.month.name, "戊寅")
    }

    /// 夏令时陷阱：1986–1991 年中国实行夏令时，民用时钟比标准时间快一小时。
    /// 同一个"手表时间"按两种时区换算，时辰会整整差一位。
    func testDaylightSavingTrap() {
        let civilZone = TimeZone(identifier: "Asia/Shanghai")!
        // 1990-06-01 13:00：Asia/Shanghai 给的是 UTC+9（夏令时）
        // 换算成标准时间就是 12:00 —— 正好跨过午时边界，时辰从「未」变「午」
        var civilCal = Calendar(identifier: .gregorian)
        civilCal.timeZone = civilZone
        let civil = civilCal.date(from:
            DateComponents(year: 1990, month: 6, day: 1, hour: 13))!
        let byCivil = Lifa.moment(at: civil, timeZone: civilZone)!
        let byStandard = Lifa.moment(at: civil, timeZone: zone)!

        XCTAssertNotEqual(byCivil.hourBranchName, byStandard.hourBranchName,
                          "按夏令时民用时间与按标准时间，时辰必须不同")
        XCTAssertEqual(byCivil.hourBranchName, "未")     // 民用时钟 13:00
        XCTAssertEqual(byStandard.hourBranchName, "午")  // 标准时间 12:00
    }

    // MARK: 四柱

    /// 立春前后的年柱与月柱切换（2026 年立春在 2 月 4 日 04:01）
    func testLichunBoundary() {
        let before = moment(2026, 2, 3, 23)
        XCTAssertEqual(before.pillars.year.name, "乙巳")
        XCTAssertEqual(before.pillars.month.name, "己丑")
        XCTAssertTrue(before.isLateZiHour)

        let after = moment(2026, 2, 4, 5)
        XCTAssertEqual(after.pillars.year.name, "丙午")
        XCTAssertEqual(after.pillars.month.name, "庚寅")
        XCTAssertFalse(after.isLateZiHour)
    }

    /// 夜子时（23 点后）日柱与农历按次日计；22 点为亥时、23 点进入子时
    func testLateZiHourShiftsDay() {
        let before = moment(2026, 9, 10, 22)
        let after = moment(2026, 9, 10, 23)
        XCTAssertFalse(before.isLateZiHour)
        XCTAssertTrue(after.isLateZiHour)
        XCTAssertEqual(before.hourBranchName, "亥")
        XCTAssertEqual(after.hourBranchName, "子")
        // 农历日期是日历日，不随夜子时换日
        XCTAssertEqual(before.lunar, after.lunar)
        // 日柱要换
        XCTAssertNotEqual(before.pillars.day.name, after.pillars.day.name)
        XCTAssertEqual(after.pillars.day.cycleIndex,
                       (before.pillars.day.cycleIndex + 1) % 60)
    }

    /// 一个完整的已知盘
    func testKnownMoment() {
        let m = moment(1990, 6, 15, 10)
        XCTAssertEqual(m.lunar.year, 1990)
        XCTAssertEqual(m.lunar.monthName, "五月")
        XCTAssertEqual(m.lunar.dayName, "廿三")
        XCTAssertEqual(m.hourBranchName, "巳")
        XCTAssertEqual(m.pillars.description, "庚午 壬午 辛亥 癸巳")
        XCTAssertEqual(m.xunKongName, "寅卯")
    }
}
