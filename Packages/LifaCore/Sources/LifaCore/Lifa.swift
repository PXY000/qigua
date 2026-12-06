import Foundation

/// 一个「时刻」的完整历法信息
public struct LifaMoment: Sendable {
    /// 该时刻的绝对时间
    public let instant: Date
    public let civilYear: Int
    public let civilMonth: Int
    public let civilDay: Int
    public let hour: Int
    public let minute: Int
    public let second: Int

    public let lunar: LunarDate
    public let pillars: FourPillars
    /// 时辰地支索引（0=子）
    public let hourBranch: Int
    /// 旬空的两个地支索引
    public let xunKong: (Int, Int)
    /// 是否已过当日 23 点（夜子时，日柱与农历按次日计）
    public let isLateZiHour: Bool
    /// 是否已过立春
    public let isAfterLichun: Bool

    public var hourBranchName: String { GanZhi.branches[hourBranch] }
    public var xunKongName: String {
        GanZhi.branches[xunKong.0] + GanZhi.branches[xunKong.1]
    }

    /// 用于起课的简要描述
    public var summary: String {
        "\(civilYear)-\(civilMonth)-\(civilDay) \(hour):\(minute) · 农历\(lunar.monthName)\(lunar.dayName) · \(hourBranchName)时 · \(pillars.description)"
    }
}

/// 历法层统一入口
public enum Lifa {

    /// 中国标准时间（固定东八区）。
    ///
    /// 命理排盘应当用**标准时间**，不能用带夏令时的民用时间：
    /// 中国在 1986–1991 年实行过夏令时，那几年夏天出生的人，
    /// 手表上是 UTC+9，标准时间却是 UTC+8，直接按手表时间起课会整整差一个时辰。
    /// 另外 `TimeZone(identifier: "Asia/Shanghai")` 在 1941、1945 等年份也会返回 UTC+9。
    public static let standardTime = TimeZone(secondsFromGMT: 8 * 3600)!

    /// 计算某一时刻的农历与四柱
    /// - Parameters:
    ///   - instant: 绝对时刻
    ///   - timeZone: 以哪个时区的民用时间换算。默认用中国标准时间（固定东八区）
    public static func moment(at instant: Date, timeZone: TimeZone = Lifa.standardTime) -> LifaMoment? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: instant)
        guard let y = c.year, let mo = c.month, let d = c.day,
              let h = c.hour, let mi = c.minute, let s = c.second else { return nil }

        // 农历日期是「日历日」，23 点后不换日：五月初五出生的人，生日就是五月初五
        guard let lunar = LunarCalendar.solarToLunar(year: y, month: mo, day: d) else { return nil }

        // 日柱则要换：夜子时（23:00 之后）归次日
        let isLateZi = h >= 23
        let dayJDN = JulianDay.number(year: y, month: mo, day: d) + (isLateZi ? 1 : 0)
        let dayPillar = GanZhiCalculator.dayPillar(julianDayNumber: dayJDN)

        let hourBranch = GanZhiCalculator.hourBranch(hour: h)
        let hourPillar = GanZhiCalculator.hourPillar(
            dayStem: dayPillar.stem, hourBranch: hourBranch)

        let ms = instant.timeIntervalSince1970 * 1000
        let afterLichun = ms >= SolarTerms.instant(year: y, index: .lichun)
        let yearPillar = GanZhiCalculator.yearPillar(gregorianYear: y, afterLichun: afterLichun)

        let monthBranch = GanZhiCalculator.monthBranch(atEpochMillis: ms, timeZone: timeZone)
        let monthPillar = GanZhiCalculator.monthPillar(
            yearStem: yearPillar.stem, monthBranch: monthBranch)

        let kong = GanZhiCalculator.xunKong(cycleIndex: dayPillar.cycleIndex)

        return LifaMoment(
            instant: instant,
            civilYear: y, civilMonth: mo, civilDay: d,
            hour: h, minute: mi, second: s,
            lunar: lunar,
            pillars: FourPillars(year: yearPillar, month: monthPillar, day: dayPillar, hour: hourPillar),
            hourBranch: hourBranch,
            xunKong: kong,
            isLateZiHour: isLateZi,
            isAfterLichun: afterLichun
        )
    }
}
