import Foundation

/// 小六壬的规则集。
///
/// - `nine`：九宫完整版（大安、留连、速喜、赤口、小吉、空亡、病符、桃花、天德）
/// - `six`：通行六宫本，只取九宫的前六位。**注意：这不等于把九宫"简化"**，
///   两者从农历四月起就会得到不同的宫位，是两个并行的规则。
public enum XiaoliurenRuleset: String, Codable, CaseIterable, Sendable {
    case nine
    case six

    public var count: Int { self == .nine ? 9 : 6 }

    public var title: String {
        switch self {
        case .nine: return "九宫（完整版）"
        case .six: return "六宫（通行本）"
        }
    }

    public var note: String {
        switch self {
        case .nine: return "九宫循环，自四月起与六宫本分道"
        case .six: return "六宫循环，流传最广的一版"
        }
    }
}

/// 小六壬的一宫
public struct XiaoliurenPalace: Sendable {
    public let name: String
    /// 方位
    public let direction: String
    /// 五行。九宫本按方位所属八卦推得，待考
    public let wuXing: String
    /// 临宫神煞（六宫本传统所载；九宫本暂缺）
    public let spirit: String
    /// 应数（六宫本传统所载；九宫本暂缺）
    public let numbers: String
    /// 吉凶等级：大吉 / 吉 / 平 / 凶 / 大凶
    public let level: String
    /// 断辞
    public let verse: String
}

/// 小六壬起课结果：三宫
public struct XiaoliurenResult: Sendable {
    public let ruleset: XiaoliurenRuleset
    public let monthIndex: Int
    public let dayIndex: Int
    public let hourIndex: Int
    /// 起课共走了几步（月 + 日 + 时）
    public let steps: Int

    private var table: [XiaoliurenPalace] { Xiaoliuren.palaces(for: ruleset) }
    public var month: XiaoliurenPalace { table[monthIndex] }
    public var day: XiaoliurenPalace { table[dayIndex] }
    public var hour: XiaoliurenPalace { table[hourIndex] }
}

/// 小六壬 · 掌诀起课
///
/// 起课法：**正月起大安**，月、日、时依次顺数，循环取模。
/// 子时是时上的第一位，落在日宫本身（走 0 步）。
public enum Xiaoliuren {

    // MARK: 九宫（完整版）

    /// 九宫各宫的属性**只以本派所传为准**：名称、方位、断辞。
    /// 五行按方位所属后天八卦推得；临宫神煞与应数本派未传，故留空，不从六宫本移入。
    public static let ninePalaces: [XiaoliurenPalace] = [
        XiaoliurenPalace(
            name: "大安", direction: "正东", wuXing: "木", spirit: "", numbers: "",
            level: "吉",
            verse: "长期看好，急则反坏。宜缓图，久后自安。若为所克，可拜三清以解。"),
        XiaoliurenPalace(
            name: "留连", direction: "东南", wuXing: "木", spirit: "", numbers: "",
            level: "凶",
            verse: "主非常痛苦，事多停滞，没有进展。凡与「二」相关者，就此打住。"),
        XiaoliurenPalace(
            name: "速喜", direction: "正南", wuXing: "火", spirit: "", numbers: "",
            level: "大吉",
            verse: "意想不到的好事，惊喜已至。若一味求稳，反可能成了惊吓。可念九天应元雷声普化天尊。"),
        XiaoliurenPalace(
            name: "赤口", direction: "正西", wuXing: "金", spirit: "", numbers: "",
            level: "大凶",
            verse: "最凶最恶。主口角、官司、受伤。两方相争，很可能受伤，凶险。"),
        XiaoliurenPalace(
            name: "小吉", direction: "正北", wuXing: "水", spirit: "", numbers: "",
            level: "平",
            verse: "主起步，所得不多，勉强可行，然有阻碍。"),
        XiaoliurenPalace(
            name: "空亡", direction: "内", wuXing: "土", spirit: "", numbers: "",
            level: "凶",
            verse: "先得后失。涉及钱财者就此作罢；现实之事很差，虚幻之事反而好。"),
        XiaoliurenPalace(
            name: "病符", direction: "西南", wuXing: "土", spirit: "", numbers: "",
            level: "凶",
            verse: "主病态与治疗，不好受，事不顺利。"),
        XiaoliurenPalace(
            name: "桃花", direction: "东北", wuXing: "土", spirit: "", numbers: "",
            level: "平",
            verse: "主人际关系与欲望。谈情说爱则好，其余皆不佳，且容易被牵绊。"),
        XiaoliurenPalace(
            name: "天德", direction: "西北", wuXing: "金", spirit: "", numbers: "",
            level: "吉",
            verse: "求人靠人。为天德所生，自有贵人相助。")
    ]

    // MARK: 六宫（通行本）

    public static let sixPalaces: [XiaoliurenPalace] = [
        XiaoliurenPalace(
            name: "大安", direction: "东方", wuXing: "木", spirit: "青龙", numbers: "一·五·七",
            level: "吉",
            verse: "身不动时，五行属木，临青龙。主安稳、守成，宜静不宜动，谋事主一、五、七。"),
        XiaoliurenPalace(
            name: "留连", direction: "北方", wuXing: "水", spirit: "玄武", numbers: "二·八·十",
            level: "平",
            verse: "卒未归时，五行属水，临玄武。主拖延、纠缠，事多反复，谋事主二、八、十。"),
        XiaoliurenPalace(
            name: "速喜", direction: "南方", wuXing: "火", spirit: "朱雀", numbers: "三·六·九",
            level: "大吉",
            verse: "人便至时，五行属火，临朱雀。主迅速、喜庆，消息在途，谋事主三、六、九。"),
        XiaoliurenPalace(
            name: "赤口", direction: "西方", wuXing: "金", spirit: "白虎", numbers: "四·七·十",
            level: "凶",
            verse: "官事凶时，五行属金，临白虎。主口舌、争执，防是非与意外，谋事主四、七、十。"),
        XiaoliurenPalace(
            name: "小吉", direction: "东南", wuXing: "木", spirit: "六合", numbers: "一·五·七",
            level: "吉",
            verse: "人来喜时，五行属木，临六合。主和合、得助，人情相向，谋事主一、五、七。"),
        XiaoliurenPalace(
            name: "空亡", direction: "中央", wuXing: "土", spirit: "勾陈", numbers: "三·六·九",
            level: "大凶",
            verse: "音信稀时，五行属土，临勾陈。主落空、虚耗，事多无着，谋事主三、六、九。")
    ]

    public static func palaces(for ruleset: XiaoliurenRuleset) -> [XiaoliurenPalace] {
        ruleset == .nine ? ninePalaces : sixPalaces
    }

    // MARK: 起课

    /// 起课。农历月 1–12、日 1–30、时辰支 0=子 … 11=亥
    public static func cast(lunarMonth: Int, lunarDay: Int, hourBranch: Int,
                            ruleset: XiaoliurenRuleset = .nine) -> XiaoliurenResult {
        let n = ruleset.count
        let m = ((lunarMonth - 1) % n + n) % n
        let d = ((m + lunarDay - 1) % n + n) % n
        let h = ((d + hourBranch) % n + n) % n
        return XiaoliurenResult(
            ruleset: ruleset,
            monthIndex: m, dayIndex: d, hourIndex: h,
            steps: (lunarMonth - 1) + (lunarDay - 1) + hourBranch
        )
    }

    /// 逐位推数（掌诀的直译），供对照测试使用
    public static func countBySteps(lunarMonth: Int, lunarDay: Int, hourBranch: Int,
                                    ruleset: XiaoliurenRuleset = .nine) -> (Int, Int, Int) {
        let n = ruleset.count
        var p = 0                                   // 正月落在「大安」
        var i = 1
        while i < lunarMonth { p = (p + 1) % n; i += 1 }
        let m = p
        i = 1
        while i < lunarDay { p = (p + 1) % n; i += 1 }    // 初一在月宫，逐日顺数
        let d = p
        i = 0
        while i < hourBranch { p = (p + 1) % n; i += 1 }  // 子时在日宫，逐时辰顺数
        return (m, d, p)
    }
}
