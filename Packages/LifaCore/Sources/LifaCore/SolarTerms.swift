import Foundation

/// 二十四节气。
///
/// 太阳视黄经由 VSOP87 截断级数算出（Meeus《Astronomical Algorithms》第 25 章），
/// 再用二分法求黄经到达目标值的精确时刻。不用近似历表 ——
/// 近似表在 1900–2100 年间约 3.8% 的节气会差一天，交节当天起课就会算错月柱。
public enum SolarTerms {

    public enum Index: Int, CaseIterable, Sendable {
        case xiaohan = 0, dahan, lichun, yushui, jingzhe, chunfen
        case qingming, guyu, lixia, xiaoman, mangzhong, xiazhi
        case xiaoshu, dashu, liqiu, chushu, bailu, qiufen
        case hanlu, shuangjiang, lidong, xiaoxue, daxue, dongzhi

        public var name: String {
            ["小寒", "大寒", "立春", "雨水", "惊蛰", "春分",
             "清明", "谷雨", "立夏", "小满", "芒种", "夏至",
             "小暑", "大暑", "立秋", "处暑", "白露", "秋分",
             "寒露", "霜降", "立冬", "小雪", "大雪", "冬至"][rawValue]
        }

        /// 是否为「节」（月柱换月的分界，十二节）
        public var isMonthBoundary: Bool { rawValue % 2 == 0 }
    }

    // MARK: - VSOP87 截断级数（A, B, C 三元组，扁平存放）

    private static let l0: [Double] = [
        175347046, 0, 0, 3341656, 4.6692568, 6283.07585, 34894, 4.6261, 12566.1517,
        3497, 2.7441, 5753.3849, 3418, 2.8289, 3.5231, 3136, 3.6277, 77713.7715,
        2676, 4.4181, 7860.4194, 2343, 6.1352, 3930.2097, 1324, 0.7425, 11506.7698,
        1273, 2.0371, 529.691, 1199, 1.1096, 1577.3435, 990, 5.233, 5884.927,
        902, 2.045, 26.298, 857, 3.508, 398.149, 780, 1.179, 5223.694,
        753, 2.533, 5507.553, 505, 4.583, 18849.228, 492, 4.205, 775.523,
        357, 2.92, 0.067, 317, 5.849, 11790.629, 284, 1.899, 796.298,
        271, 0.315, 10977.079, 243, 0.345, 5486.778, 206, 4.806, 2544.314,
        205, 1.869, 5573.143, 202, 2.458, 6069.777, 156, 0.833, 213.299,
        132, 3.411, 2942.463, 126, 1.083, 20.775, 115, 0.645, 0.98,
        103, 0.636, 4694.003, 102, 0.976, 15720.839, 102, 4.267, 7.114,
        99, 6.21, 2146.17, 98, 0.68, 155.42, 86, 5.98, 161000.69,
        85, 1.3, 6275.96, 85, 3.67, 71430.7, 80, 1.81, 17260.15,
        79, 3.04, 12036.46, 75, 1.76, 5088.63, 74, 3.5, 3154.69,
        74, 4.68, 801.82, 70, 0.83, 9437.76, 62, 3.98, 8827.39,
        61, 1.82, 7084.9, 57, 2.78, 6286.6, 56, 4.39, 14143.5,
        56, 3.47, 6279.55, 52, 0.19, 12139.55, 52, 1.33, 1748.02,
        51, 0.28, 5856.48, 49, 0.49, 1194.45, 41, 5.37, 8429.24,
        41, 2.4, 19651.05, 39, 6.17, 10447.39, 37, 6.04, 10213.29,
        37, 2.57, 1059.38, 36, 1.71, 2352.87, 36, 1.78, 6812.77,
        33, 0.59, 17789.85, 30, 0.44, 83996.85, 30, 2.74, 1349.87,
        25, 3.16, 4690.48
    ]

    private static let l1: [Double] = [
        628331966747, 0, 0, 206059, 2.678235, 6283.07585, 4303, 2.6351, 12566.1517,
        425, 1.59, 3.523, 119, 5.796, 26.298, 109, 2.966, 1577.344,
        93, 2.59, 18849.23, 72, 1.14, 529.69, 68, 1.87, 398.15,
        67, 4.41, 5507.55, 59, 2.89, 5223.69, 56, 2.17, 155.42,
        45, 0.4, 796.3, 36, 0.47, 775.52, 29, 2.65, 7.11,
        21, 5.34, 0.98, 19, 1.85, 5486.78, 19, 4.97, 213.3,
        17, 2.99, 6275.96, 16, 0.03, 2544.31, 16, 1.43, 2146.17,
        15, 1.21, 10977.08, 12, 2.83, 1748.02, 12, 3.26, 5088.63,
        12, 5.27, 1194.45, 12, 2.08, 4694, 11, 0.77, 553.57,
        10, 1.3, 6286.6, 10, 4.24, 1349.87, 9, 2.7, 242.73,
        9, 5.64, 951.72, 8, 5.3, 2352.87, 6, 2.65, 9437.76,
        6, 4.67, 4690.48
    ]

    private static let l2: [Double] = [
        52919, 0, 0, 8720, 1.0721, 6283.0758, 309, 0.867, 12566.152,
        27, 0.05, 3.52, 16, 5.19, 26.3, 16, 3.68, 155.42,
        10, 0.76, 18849.23, 9, 2.06, 77713.77, 7, 0.83, 775.52,
        5, 4.66, 1577.34, 4, 1.03, 7.11, 4, 3.44, 5573.14,
        3, 5.14, 796.3, 3, 6.05, 5507.55, 3, 1.19, 242.73,
        3, 6.12, 529.69, 3, 0.31, 398.15, 3, 2.28, 553.57,
        2, 4.38, 5223.69, 2, 3.75, 0.98
    ]

    private static let l3: [Double] = [
        289, 5.844, 6283.076, 35, 0, 0, 17, 5.49, 12566.15,
        3, 5.2, 155.42, 1, 4.72, 3.52, 1, 5.3, 18849.23, 1, 5.97, 242.73
    ]

    private static let l4: [Double] = [114, 3.142, 0, 8, 4.13, 6283.08, 1, 3.84, 12566.15]
    private static let l5: [Double] = [1, 3.14, 0]

    private static func sum(_ terms: [Double], _ tau: Double) -> Double {
        var s = 0.0
        var i = 0
        while i < terms.count {
            s += terms[i] * cos(terms[i + 1] + terms[i + 2] * tau)
            i += 3
        }
        return s
    }

    /// 太阳视黄经（度，0–360）
    public static func apparentLongitude(julianDay jd: Double) -> Double {
        let t = (jd - 2_451_545) / 36_525
        let tau = t / 10
        var l = sum(l0, tau)
        l += sum(l1, tau) * tau
        l += sum(l2, tau) * tau * tau
        l += sum(l3, tau) * pow(tau, 3)
        l += sum(l4, tau) * pow(tau, 4)
        l += sum(l5, tau) * pow(tau, 5)
        l /= 1e8
        let theta = l * 180 / .pi + 180
        let omega = (125.04452 - 1934.136261 * t) * .pi / 180
        let lambda = theta - 0.09033 / 3600 - 17.2 * sin(omega) / 3600 - 20.4898 / 3600
        return (lambda.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
    }

    /// 各节气的目标黄经、以及粗略的日期（用于求根初值）
    private static let targets: [Double] = [
        285, 300, 315, 330, 345, 0, 15, 30, 45, 60, 75, 90,
        105, 120, 135, 150, 165, 180, 195, 210, 225, 240, 255, 270
    ]
    private static let guesses: [(Int, Int)] = [
        (1, 6), (1, 20), (2, 4), (2, 19), (3, 6), (3, 21),
        (4, 5), (4, 20), (5, 6), (5, 21), (6, 6), (6, 21),
        (7, 7), (7, 23), (8, 8), (8, 23), (9, 8), (9, 23),
        (10, 8), (10, 23), (11, 7), (11, 22), (12, 7), (12, 22)
    ]

    private static var cache: [Int: Double] = [:]
    private static let cacheLock = NSLock()

    /// 某年某个节气的精确时刻（Unix 毫秒）
    public static func instant(year: Int, index: Index) -> Double {
        let key = year * 100 + index.rawValue
        cacheLock.lock()
        if let hit = cache[key] { cacheLock.unlock(); return hit }
        cacheLock.unlock()

        let target = targets[index.rawValue]
        let g = guesses[index.rawValue]
        let guess = JulianDay.fromEpochMillis(
            DateComponents(calendar: Calendar(identifier: .gregorian),
                           timeZone: TimeZone(identifier: "UTC"),
                           year: year, month: g.0, day: g.1).date!.timeIntervalSince1970 * 1000)

        func diff(_ jd: Double) -> Double {
            var d = apparentLongitude(julianDay: jd) - target
            while d > 180 { d -= 360 }
            while d < -180 { d += 360 }
            return d
        }

        var lo = guess - 7, hi = guess + 7
        if !(diff(lo) < 0 && diff(hi) > 0) {
            // 兜底：逐步扩大搜索窗口
            var i = 0
            while i < 40 && !(diff(lo) < 0 && diff(hi) > 0) { lo -= 1; hi += 1; i += 1 }
        }
        for _ in 0..<80 {
            let mid = (lo + hi) / 2
            if diff(mid) < 0 { lo = mid } else { hi = mid }
        }
        // 级数算出来的是力学时（TT），民用时间用的是世界时（UT），需扣除 ΔT
        let ms = JulianDay.epochMillis(from: (lo + hi) / 2) - deltaT(secondsForYear: Double(year)) * 1000
        cacheLock.lock(); cache[key] = ms; cacheLock.unlock()
        return ms
    }

    /// ΔT = TT − UT（秒）。采用 Espenak & Meeus 的分段多项式，
    /// 覆盖 1900–2150，误差在数秒量级。
    public static func deltaT(secondsForYear y: Double) -> Double {
        if y >= 1900, y < 1920 {
            let t = y - 1900
            return -2.79 + 1.494119 * t - 0.0598939 * t * t + 0.0061966 * pow(t, 3) - 0.000197 * pow(t, 4)
        } else if y >= 1920, y < 1941 {
            let t = y - 1920
            return 21.20 + 0.84493 * t - 0.076100 * t * t + 0.0020936 * pow(t, 3)
        } else if y >= 1941, y < 1961 {
            let t = y - 1950
            return 29.07 + 0.407 * t - t * t / 233 + pow(t, 3) / 2547
        } else if y >= 1961, y < 1986 {
            let t = y - 1975
            return 45.45 + 1.067 * t - t * t / 260 - pow(t, 3) / 718
        } else if y >= 1986, y < 2005 {
            let t = y - 2000
            return 63.86 + 0.3345 * t - 0.060374 * t * t + 0.0017275 * pow(t, 3)
                + 0.000651814 * pow(t, 4) + 0.00002373599 * pow(t, 5)
        } else if y >= 2005, y < 2050 {
            let t = y - 2000
            return 62.92 + 0.32217 * t + 0.005589 * t * t
        } else if y >= 2050, y <= 2150 {
            let u = (y - 1820) / 100
            return -20 + 32 * u * u - 0.5628 * (2150 - y)
        }
        // 1900 之前用 1900 的值兜底
        return -2.79
    }

    /// 某年某个节气所在的北京日期（东八区）的「日」
    public static func dayInChina(year: Int, index: Index) -> Int {
        let d = Date(timeIntervalSince1970: (instant(year: year, index: index) + 8 * 3_600_000) / 1000)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal.component(.day, from: d)
    }
}
