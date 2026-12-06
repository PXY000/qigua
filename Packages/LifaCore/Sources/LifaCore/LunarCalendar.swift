import Foundation

/// 农历日期
public struct LunarDate: Equatable, Sendable {
    public let year: Int
    /// 月份 1–12（闰月时 isLeapMonth 为 true）
    public let month: Int
    public let day: Int
    public let isLeapMonth: Bool

    public init(year: Int, month: Int, day: Int, isLeapMonth: Bool) {
        self.year = year
        self.month = month
        self.day = day
        self.isLeapMonth = isLeapMonth
    }

    public var monthName: String {
        let names = ["正", "二", "三", "四", "五", "六", "七", "八", "九", "十", "冬", "腊"]
        return (isLeapMonth ? "闰" : "") + names[month - 1] + "月"
    }

    public var dayName: String {
        let n = ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
        if day <= 10 { return "初" + n[day] }
        if day < 20 { return "十" + n[day - 10] }
        if day == 20 { return "二十" }
        if day < 30 { return "廿" + n[day - 20] }
        return "三十"
    }
}

/// 公历↔农历转换（基准与 LunarTable 一致：1900-01-31 为农历庚子年正月初一）
public enum LunarCalendar {

    /// 公历 → 农历
    public static func solarToLunar(year: Int, month: Int, day: Int) -> LunarDate? {
        guard year >= LunarTable.firstYear, year <= LunarTable.lastYear else { return nil }
        var offset = JulianDay.number(year: year, month: month, day: day)
            - JulianDay.number(year: 1900, month: 1, day: 31)
        guard offset >= 0 else { return nil }

        var y = LunarTable.firstYear
        var temp = 0
        while y < LunarTable.lastYear + 1 && offset > 0 {
            temp = LunarTable.yearDays(y)
            offset -= temp
            y += 1
        }
        if offset < 0 { offset += temp; y -= 1 }
        let lunarYear = y

        let leap = LunarTable.leapMonth(lunarYear)
        var isLeap = false
        var m = 1
        while m < 13 && offset > 0 {
            if leap > 0 && m == leap + 1 && !isLeap {
                m -= 1
                isLeap = true
                temp = LunarTable.leapDays(lunarYear)
            } else {
                temp = LunarTable.monthDays(lunarYear, m)
            }
            if isLeap && m == leap + 1 { isLeap = false }
            offset -= temp
            m += 1
        }
        if offset == 0 && leap > 0 && m == leap + 1 {
            if isLeap { isLeap = false } else { isLeap = true; m -= 1 }
        }
        if offset < 0 { offset += temp; m -= 1 }

        return LunarDate(year: lunarYear, month: m, day: offset + 1, isLeapMonth: isLeap)
    }

    /// 农历 → 公历
    public static func lunarToSolar(_ lunar: LunarDate) -> (year: Int, month: Int, day: Int)? {
        let y = lunar.year
        guard y >= LunarTable.firstYear, y <= LunarTable.lastYear,
              lunar.month >= 1, lunar.month <= 12, lunar.day >= 1 else { return nil }

        var offset = 0
        for i in LunarTable.firstYear..<y { offset += LunarTable.yearDays(i) }

        let leap = LunarTable.leapMonth(y)
        for m in 1..<lunar.month {
            offset += LunarTable.monthDays(y, m)
            if leap == m { offset += LunarTable.leapDays(y) }
        }
        if lunar.isLeapMonth {
            guard leap == lunar.month else { return nil }
            offset += LunarTable.monthDays(y, lunar.month)
        }
        let limit = lunar.isLeapMonth
            ? LunarTable.leapDays(y)
            : LunarTable.monthDays(y, lunar.month)
        guard lunar.day <= limit else { return nil }
        offset += lunar.day - 1

        let jd = JulianDay.number(year: 1900, month: 1, day: 31) + offset
        return JulianDay.civil(from: jd)
    }
}
