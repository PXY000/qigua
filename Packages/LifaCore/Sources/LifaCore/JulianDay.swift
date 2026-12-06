import Foundation

/// 儒略日。历法层的所有日期运算都走这里，避免受时区与夏令时影响。
public enum JulianDay {

    /// 公历（格里高利历）年月日 → 儒略日数
    public static func number(year: Int, month: Int, day: Int) -> Int {
        let a = (14 - month) / 12
        let y = year + 4800 - a
        let m = month + 12 * a - 3
        return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    /// 儒略日数 → 公历年月日
    public static func civil(from number: Int) -> (year: Int, month: Int, day: Int) {
        let a = number + 32044
        let b = (4 * a + 3) / 146097
        let c = a - 146097 * b / 4
        let d = (4 * c + 3) / 1461
        let e = c - 1461 * d / 4
        let m = (5 * e + 2) / 153
        let day = e - (153 * m + 2) / 5 + 1
        let month = m + 3 - 12 * (m / 10)
        let year = 100 * b + d - 4800 + m / 10
        return (year, month, day)
    }

    /// Unix 毫秒时间戳 → 儒略日（含小数）
    public static func fromEpochMillis(_ ms: Double) -> Double {
        ms / 86_400_000 + 2_440_587.5
    }

    /// 儒略日（含小数）→ Unix 毫秒时间戳
    public static func epochMillis(from jd: Double) -> Double {
        (jd - 2_440_587.5) * 86_400_000
    }
}
