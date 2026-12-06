import Foundation
import LifaCore

/// 所问之事，决定取哪个六亲为用神
public enum QuestionCategory: String, CaseIterable, Sendable {
    case general, wealth, career, love, health, travel, study, lost

    public var name: String {
        switch self {
        case .general: return "综合"
        case .wealth: return "财运"
        case .career: return "事业"
        case .love: return "感情"
        case .health: return "健康"
        case .travel: return "出行"
        case .study: return "学业"
        case .lost: return "寻物"
        }
    }

    /// 用神取哪一个六亲；综合取世爻
    public var yongShen: String {
        switch self {
        case .general: return "世爻"
        case .wealth, .love, .lost: return "妻财"
        case .career, .health: return "官鬼"
        case .travel, .study: return "父母"
        }
    }

    public var hint: String {
        switch self {
        case .general: return "以世爻为我，观用神向背。"
        case .wealth: return "财爻为用，喜生扶、忌空破。"
        case .career: return "官鬼为用，喜得地、忌受克。"
        case .love: return "以财官为用，观生合与冲克。"
        case .health: return "官鬼为病，子孙为药。"
        case .travel: return "父母为用，主舟车行程。"
        case .study: return "父母为用，主文书与师傅。"
        case .lost: return "以财爻为用，观其所落方位。"
        }
    }
}

/// 纳甲装卦后的一爻
public struct NajiaLine: Sendable {
    public let position: Int        // 1–6，自初爻起
    public let branch: Int          // 地支索引
    public let wuXing: String
    public let liuQin: String
    public let liuShen: String
    public let isYang: Bool
    public let isShi: Bool
    public let isYing: Bool
    public let isKong: Bool
    public let isMoving: Bool
    public let changedBranch: Int?
    public let changedLiuQin: String?

    public var branchName: String { GanZhi.branches[branch] }
    public var changedBranchName: String? { changedBranch.map { GanZhi.branches[$0] } }
}

/// 纳甲装卦结果
public struct NajiaResult: Sendable {
    public let palace: String
    public let palaceWuXing: String
    public let shiYao: Int
    public let yingYao: Int
    public let lines: [NajiaLine]      // 自初爻起

    /// 依所问之事取用神。找不到该六亲时退而取世爻。
    public func yongShen(for category: QuestionCategory) -> NajiaLine {
        if category == .general { return lines[shiYao - 1] }
        if let hit = lines.first(where: { $0.liuQin == category.yongShen }) { return hit }
        return lines[shiYao - 1]
    }
}

/// 纳甲六爻 · 京房八宫装卦
public enum Najia {

    /// 六神起例（按日干）：甲乙起青龙、丙丁起朱雀、戊起勾陈、己起螣蛇、庚辛起白虎、壬癸起玄武
    public static let liuShenStart = [0, 0, 1, 1, 2, 3, 4, 4, 5, 5]   // 甲…癸

    /// 装卦
    /// - Parameters:
    ///   - gua: 本卦
    ///   - dayStem: 日干索引（0=甲）
    ///   - xunKong: 旬空的两个地支索引
    ///   - movingLine: 动爻（1–6）
    ///   - palaceOverride: 变卦装卦时沿用本卦宫
    public static func zhuang(gua: Hexagram,
                              dayStem: Int,
                              xunKong: [Int],
                              movingLine: Int,
                              palaceOverride: String? = nil,
                              changedGua: Hexagram? = nil) -> NajiaResult {
        zhuang(gua: gua, dayStem: dayStem, xunKong: xunKong, movingLines: [movingLine],
               palaceOverride: palaceOverride, changedGua: changedGua)
    }

    /// 装卦（可多爻动）
    /// - Parameters:
    ///   - gua: 本卦
    ///   - dayStem: 日干索引（0=甲）
    ///   - xunKong: 旬空的两个地支索引
    ///   - movingLines: 动爻集合（1–6，可空可多）
    ///   - palaceOverride: 变卦装卦时沿用本卦宫
    public static func zhuang(gua: Hexagram,
                              dayStem: Int,
                              xunKong: [Int],
                              movingLines: [Int],
                              palaceOverride: String? = nil,
                              changedGua: Hexagram? = nil) -> NajiaResult {
        let palace = palaceOverride ?? gua.palace
        let palaceWuXing = GuaTables.guaWuXing[palace]!
        let inner = GuaTables.naJia[gua.lowerName]!.inner
        let outer = GuaTables.naJia[gua.upperName]!.outer
        let branches = inner + outer
        let moving = Set(movingLines)

        let changedInner = changedGua.map { GuaTables.naJia[$0.lowerName]!.inner } ?? []
        let changedOuter = changedGua.map { GuaTables.naJia[$0.upperName]!.outer } ?? []
        let changedBranches = changedInner + changedOuter

        let shi = gua.shiYao
        let ying = gua.yingYao
        let start = liuShenStart[dayStem % 10]

        var lines: [NajiaLine] = []
        for i in 0..<6 {
            let b = branches[i]
            let isMoving = moving.contains(i + 1)
            lines.append(NajiaLine(
                position: i + 1,
                branch: b,
                wuXing: GuaTables.branchWuXing[b],
                liuQin: GuaTables.liuQin(palaceWuXing: palaceWuXing, lineBranch: b),
                liuShen: GuaTables.liuShen[(start + i) % 6],
                isYang: gua.lines[i] == 1,
                isShi: (i + 1) == shi,
                isYing: (i + 1) == ying,
                isKong: xunKong.contains(b),
                isMoving: isMoving,
                changedBranch: isMoving && !changedBranches.isEmpty ? changedBranches[i] : nil,
                changedLiuQin: isMoving && !changedBranches.isEmpty
                    ? GuaTables.liuQin(palaceWuXing: palaceWuXing, lineBranch: changedBranches[i]) : nil
            ))
        }

        return NajiaResult(palace: palace, palaceWuXing: palaceWuXing,
                           shiYao: shi, yingYao: ying, lines: lines)
    }

    /// 本卦与变卦一并装卦（变卦沿用本卦宫）
    public static func zhuangWithChanged(ben: Hexagram, movingLine: Int,
                                         dayStem: Int, xunKong: [Int]) -> (ben: NajiaResult, bian: NajiaResult) {
        zhuangWithChanged(ben: ben, movingLines: [movingLine], dayStem: dayStem, xunKong: xunKong)
    }

    /// 本卦与变卦一并装卦（可多爻动，变卦沿用本卦宫）
    public static func zhuangWithChanged(ben: Hexagram, movingLines: [Int],
                                         dayStem: Int, xunKong: [Int]) -> (ben: NajiaResult, bian: NajiaResult) {
        let moving = Array(Set(movingLines.filter { (1...6).contains($0) })).sorted()
        let bian = ben.changing(moving)
        let a = zhuang(gua: ben, dayStem: dayStem, xunKong: xunKong, movingLines: moving)
        let b = zhuang(gua: bian, dayStem: dayStem, xunKong: xunKong, movingLines: moving,
                       palaceOverride: a.palace, changedGua: nil)
        return (a, b)
    }
}
