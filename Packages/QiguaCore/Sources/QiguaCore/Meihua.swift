import Foundation

/// 梅花易数：体用关系
public struct MeihuaRelation: Sendable {
    public let key: String      // yongShengTi / biHe / tiShengYong / tiKeYong / yongKeTi
    public let text: String
    public let level: String    // 吉 / 小吉 / 平 / 凶
    public let score: Double

    /// 关系编码：0 用生体、1 比和、2 体生用、3 体克用、4 用克体
    public var code: Int {
        switch key {
        case "yongShengTi": return 0
        case "biHe": return 1
        case "tiShengYong": return 2
        case "tiKeYong": return 3
        default: return 4
        }
    }
}

/// 梅花易数起卦结果
public struct MeihuaResult: Sendable {
    public let ben: Hexagram
    public let hu: Hexagram
    public let bian: Hexagram
    /// 动爻（1–6，自初爻起）。时间起卦恒为一爻；摇卦可以多爻，也可以六爻安静。
    public let movingLines: [Int]
    public let ti: String          // 体卦（不动者）
    public let yong: String        // 用卦（动者）
    public let tiWuXing: String
    public let yongWuXing: String
    public let relation: MeihuaRelation

    /// 主爻（第一动爻）。无动爻时为 0。
    public var movingLine: Int { movingLines.first ?? 0 }
}

/// 梅花易数 · 时间起卦
///
/// 起卦法：年支数 + 农历月 + 农历日 之和，除以八取余为上卦；
/// 再加时辰数，除以八取余为下卦，除以六取余为动爻。
/// 余零取满数（卦取八、爻取六）。
public enum Meihua {

    /// 体用生克
    public static func relation(yong: String, ti: String) -> MeihuaRelation {
        if yong == ti {
            return MeihuaRelation(key: "biHe", text: "体用比和，同气相求，谋为顺遂。", level: "吉", score: 2)
        }
        if GuaTables.sheng[yong] == ti {
            return MeihuaRelation(key: "yongShengTi", text: "用生体，外力相扶，事有所成。", level: "吉", score: 3)
        }
        if GuaTables.sheng[ti] == yong {
            return MeihuaRelation(key: "tiShengYong", text: "体生用，耗己之气，付出多于所得。", level: "平", score: -1)
        }
        if GuaTables.ke[ti] == yong {
            return MeihuaRelation(key: "tiKeYong", text: "体克用，事在掌握，然须费力。", level: "小吉", score: 1)
        }
        return MeihuaRelation(key: "yongKeTi", text: "用克体，外力相逼，事多阻碍。", level: "凶", score: -3)
    }

    /// 由上下卦与动爻组装（纳甲层也复用）
    public static func compose(upper: Int, lower: Int, movingLine: Int) -> MeihuaResult {
        compose(upper: upper, lower: lower, movingLines: [movingLine])
    }

    /// 由上下卦与若干动爻组装。
    ///
    /// 体用取法：**动者为用、不动者为体**；多爻动时，取动爻多的那一卦为用；
    /// 上下动爻数相同（含上下各动一爻）则取上卦为用；六爻安静则内卦为体、外卦为用。
    public static func compose(upper: Int, lower: Int, movingLines: [Int]) -> MeihuaResult {
        let moving = Array(Set(movingLines.filter { (1...6).contains($0) })).sorted()
        let ben = Hexagram(upper: upper, lower: lower)
        let bian = ben.changing(moving)
        let (tiIndex, yongIndex) = tiYong(upper: upper, lower: lower, movingLines: moving)
        let ti = GuaTables.trigrams[tiIndex].name
        let yong = GuaTables.trigrams[yongIndex].name
        return MeihuaResult(
            ben: ben, hu: ben.hu, bian: bian, movingLines: moving,
            ti: ti, yong: yong,
            tiWuXing: GuaTables.guaWuXing[ti]!,
            yongWuXing: GuaTables.guaWuXing[yong]!,
            relation: relation(yong: GuaTables.guaWuXing[yong]!, ti: GuaTables.guaWuXing[ti]!)
        )
    }

    /// 体用之分：返回（体卦下标, 用卦下标）
    public static func tiYong(upper: Int, lower: Int, movingLines: [Int]) -> (ti: Int, yong: Int) {
        if movingLines.isEmpty { return (lower, upper) }
        let upperMoves = movingLines.filter { $0 >= 4 }.count
        let lowerMoves = movingLines.filter { $0 <= 3 }.count
        // 动爻多者为用；均分（含上下各动一爻）取上卦为用
        return lowerMoves > upperMoves ? (upper, lower) : (lower, upper)
    }

    /// 时间起卦。- Parameter yearBranch: 年支索引（0=子）；hourBranch: 时辰支索引（0=子）
    public static func cast(yearBranch: Int, lunarMonth: Int, lunarDay: Int, hourBranch: Int) -> MeihuaResult {
        let yearOrdinal = yearBranch + 1            // 子为 1
        let hourOrdinal = hourBranch + 1            // 子为 1
        let sum = yearOrdinal + lunarMonth + lunarDay
        let upperNumber = sum % 8 == 0 ? 8 : sum % 8
        let lowerTotal = sum + hourOrdinal
        let lowerNumber = lowerTotal % 8 == 0 ? 8 : lowerTotal % 8
        let moving = lowerTotal % 6 == 0 ? 6 : lowerTotal % 6
        return compose(upper: upperNumber - 1, lower: lowerNumber - 1, movingLine: moving)
    }
}
