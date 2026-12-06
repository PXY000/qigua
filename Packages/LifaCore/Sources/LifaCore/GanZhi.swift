import Foundation

/// 干支（天干 + 地支）
public struct GanZhi: Equatable, Sendable {
    public let stem: Int      // 0=甲 … 9=癸
    public let branch: Int    // 0=子 … 11=亥

    public init(stem: Int, branch: Int) {
        self.stem = stem
        self.branch = branch
    }

    public static let stems = ["甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"]
    public static let branches = ["子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"]

    public var name: String { GanZhi.stems[stem] + GanZhi.branches[branch] }

    /// 六十甲子序号（0=甲子）；干支阴阳不一致时无解，返回 -1
    public var cycleIndex: Int {
        guard stem % 2 == branch % 2 else { return -1 }
        for i in 0..<60 where i % 10 == stem && i % 12 == branch { return i }
        return -1
    }

    public init(cycleIndex: Int) {
        let i = ((cycleIndex % 60) + 60) % 60
        self.init(stem: i % 10, branch: i % 12)
    }
}

/// 四柱
public struct FourPillars: Equatable, Sendable {
    public let year: GanZhi
    public let month: GanZhi
    public let day: GanZhi
    public let hour: GanZhi

    public init(year: GanZhi, month: GanZhi, day: GanZhi, hour: GanZhi) {
        self.year = year
        self.month = month
        self.day = day
        self.hour = hour
    }

    public var description: String {
        [year.name, month.name, day.name, hour.name].joined(separator: " ")
    }
}

/// 干支推算规则
public enum GanZhiCalculator {

    /// 年柱：以立春为界换年（子平法）
    public static func yearPillar(gregorianYear: Int, afterLichun: Bool) -> GanZhi {
        let y = afterLichun ? gregorianYear : gregorianYear - 1
        return GanZhi(cycleIndex: ((y - 4) % 60 + 60) % 60)
    }

    /// 月柱：地支由节气定，天干用五虎遁由年干推
    /// - Parameter monthBranch: 月支索引（0=子 … 11=亥），寅月对应 2
    public static func monthPillar(yearStem: Int, monthBranch: Int) -> GanZhi {
        // 五虎遁：甲己起丙寅、乙庚起戊寅、丙辛起庚寅、丁壬起壬寅、戊癸起甲寅
        let tigerStart = [2, 4, 6, 8, 0][yearStem % 5]
        let order = ((monthBranch - 2) % 12 + 12) % 12   // 寅月为 0
        let stem = ((tigerStart + order) % 10 + 10) % 10
        return GanZhi(stem: stem, branch: monthBranch)
    }

    /// 日柱：由儒略日推，锚点为 1949-10-01 甲子日
    public static func dayPillar(year: Int, month: Int, day: Int) -> GanZhi {
        dayPillar(julianDayNumber: JulianDay.number(year: year, month: month, day: day))
    }

    /// 日柱：直接由儒略日数推
    public static func dayPillar(julianDayNumber jd: Int) -> GanZhi {
        GanZhi(cycleIndex: ((jd + 49) % 60 + 60) % 60)
    }

    /// 时柱：地支由时辰定，天干用五鼠遁由日干推
    /// - Parameter hourBranch: 0=子 … 11=亥
    public static func hourPillar(dayStem: Int, hourBranch: Int) -> GanZhi {
        // 五鼠遁：甲己还加甲、乙庚丙作初、丙辛从戊起、丁壬庚子居、戊癸何方发、壬子是真途
        let ratStart = [0, 2, 4, 6, 8][dayStem % 5]
        let stem = ((ratStart + hourBranch) % 10 + 10) % 10
        return GanZhi(stem: stem, branch: hourBranch)
    }

    /// 时辰地支索引：23 点与 0 点同为子时
    public static func hourBranch(hour: Int) -> Int {
        (((hour + 1) % 24) / 2) % 12
    }

    /// 旬空（空亡）。返回两个地支索引
    public static func xunKong(cycleIndex: Int) -> (Int, Int) {
        let xun = (cycleIndex % 60) / 10
        let z = (xun * 10) % 12
        return ((z + 10) % 12, (z + 11) % 12)
    }

    /// 月支：以十二「节」的精确时刻为界
    public static func monthBranch(atEpochMillis ms: Double, timeZone: TimeZone) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let year = calendar.component(.year, from: Date(timeIntervalSince1970: ms / 1000))

        var best = -Double.greatestFiniteMagnitude
        var branch = 1   // 默认丑月
        for y in [year - 1, year] {
            for i in SolarTerms.Index.allCases where i.isMonthBoundary {
                let t = SolarTerms.instant(year: y, index: i)
                if t <= ms && t > best {
                    best = t
                    branch = ((i.rawValue / 2 + 1) % 12 + 12) % 12   // 小寒→丑、立春→寅、惊蛰→卯 …
                }
            }
        }
        return branch
    }

    /// 往后找最近的、日支落在指定集合中的一天（用于「出空」应期）
    public static func nextDay(fromMillis ms: Double, branches: [Int]) -> (millis: Double, branch: Int, days: Int)? {
        for i in 1...15 {
            let t = ms + Double(i) * 86_400_000
            let d = Date(timeIntervalSince1970: (t + 8 * 3_600_000) / 1000)
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = TimeZone(identifier: "UTC")!
            let y = cal.component(.year, from: d)
            let m = cal.component(.month, from: d)
            let day = cal.component(.day, from: d)
            let gz = dayPillar(year: y, month: m, day: day)
            if branches.contains(gz.branch) {
                return (t, gz.branch, i)
            }
        }
        return nil
    }
}
