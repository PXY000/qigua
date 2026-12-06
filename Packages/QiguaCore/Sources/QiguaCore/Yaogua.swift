import Foundation

/// 起卦方式
public enum CastMethod: String, Codable, CaseIterable, Sendable {
    /// 以按下那一刻的时间起课（小六壬 + 梅花时间起卦 + 纳甲）
    case time
    /// 手摇三枚铜钱六次
    case coins

    public var name: String {
        switch self {
        case .time: return "时刻起课"
        case .coins: return "手动摇卦"
        }
    }
}

/// 一爻的摇卦记录。
///
/// 三枚铜钱，以**背面（无字的一面）为阳面**计数：
///
/// | 背数 | 卦名 | 爻值 | 爻象 | 动否 |
/// |---|---|---|---|---|
/// | 三背 | 重 | 9 老阳 | 阳 | 动 |
/// | 两背一字 | 拆 | 8 少阴 | 阴 | 静 |
/// | 一背两字 | 单 | 7 少阳 | 阳 | 静 |
/// | 三字（无背） | 交 | 6 老阴 | 阴 | 动 |
///
/// 与《大衍筮法》的四象一一对应：老阳主变、老阴主变，少阳少阴不变。
/// 概率为 1/8、3/8、3/8、1/8，与蓍草十八变同分布。
public struct YaoThrow: Sendable, Equatable {
    /// 三枚铜钱，`true` 记「背」
    public let coins: [Bool]

    public init(coins: [Bool]) {
        precondition(coins.count == 3, "一爻只摇三枚铜钱")
        self.coins = coins
    }

    /// 三背为老阳、三字为老阴：爻值 = 6 + 背数
    public var value: Int { 6 + coins.filter { $0 }.count }

    public var backCount: Int { coins.filter { $0 }.count }
    public var isYang: Bool { value == 7 || value == 9 }
    public var isMoving: Bool { value == 6 || value == 9 }

    /// 单、拆、重、交 —— 古法对四象的称呼
    public var signName: String {
        switch value {
        case 6: return "交"
        case 7: return "单"
        case 8: return "拆"
        default: return "重"
        }
    }

    public var signNote: String {
        switch value {
        case 6: return "老阴"
        case 7: return "少阳"
        case 8: return "少阴"
        default: return "老阳"
        }
    }

    /// 逐枚记录：背记「背」，字记「字」
    public var coinsText: String {
        coins.map { $0 ? "背" : "字" }.joined(separator: "·")
    }

    /// 逐枚符号：● 背 · ○ 字
    public var coinsSymbol: String {
        coins.map { $0 ? "●" : "○" }.joined()
    }

    /// 随机摇一爻。用系统随机源，不落库、不可复现，只能从存档里的爻值还原。
    public static func random() -> YaoThrow {
        YaoThrow(coins: (0..<3).map { _ in Bool.random() })
    }
}

/// 手摇六爻所得：初爻在前，上爻在后
public struct Yaogua: Sendable, Equatable {
    public let yaos: [YaoThrow]

    public init(yaos: [YaoThrow]) {
        precondition(yaos.count == 6, "摇卦须摇满六爻")
        self.yaos = yaos
    }

    /// 由存档中的六个爻值（6/7/8/9，初爻在前）还原
    public init?(values: [Int]) {
        guard values.count == 6, values.allSatisfy({ (6...9).contains($0) }) else { return nil }
        // 只需还原阴阳与动静，铜钱正反面按背数补一个规范排布
        self.yaos = values.map { v in
            let backs = v - 6
            return YaoThrow(coins: (0..<3).map { $0 < backs })
        }
    }

    public var lines: [Int] { yaos.map(\.value) }
    public var isYang: [Bool] { yaos.map(\.isYang) }
    /// 动爻（1–6，自初爻起），可空可多
    public var movingLines: [Int] { yaos.enumerated().compactMap { $1.isMoving ? $0 + 1 : nil } }

    public var ben: Hexagram { Hexagram(lines: yaos.map { $0.isYang ? 1 : 0 }) }
    public var bian: Hexagram { ben.changing(movingLines) }
    public var movingCount: Int { movingLines.count }

    /// 六爻是否安静
    public var isStatic: Bool { movingLines.isEmpty }
    /// 六爻全动
    public var isFullyMoving: Bool { movingLines.count == 6 }
    /// 五爻俱动、一爻独静
    public var lonelyStaticLine: Int? {
        guard movingCount == 5 else { return nil }
        let staticLines = (1...6).filter { !movingLines.contains($0) }
        return staticLines.first
    }

    /// 起卦特殊格局的说明；无特殊格局时返回 nil
    public var patternNote: String? {
        if isStatic {
            return "六爻安静，一爻不动。事尚无变化，以本卦与用神为主，不取变爻之象。"
        }
        if let lonely = lonelyStaticLine {
            return "五爻俱动，独第\(lonely)爻安静。取这一爻为枢，兼看变卦所示之势。"
        }
        if isFullyMoving {
            if ben.name == "乾为天" {
                return "六爻皆动，乾卦用九：「见群龙无首，吉」。宜总观大势，不逐爻细断。"
            }
            if ben.name == "坤为地" {
                return "六爻皆动，坤卦用六：「利永贞」。宜总观大势，不逐爻细断。"
            }
            return "六爻全动，属乱动之卦。宜统观本卦与变卦的气势，不宜按常规逐爻碎断。"
        }
        return nil
    }
}
