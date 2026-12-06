import Foundation
import LifaCore
import QiguaCore
import ZiweiCore

/// 命卦相参。
///
/// 卦看的是「这件事此刻的势」，命盘看的是「你在哪一段时间里做这件事」。
/// 两者不是互相打分，而是分工：卦定事情的顺逆，命盘定这件事落在你生命的哪一格、由谁在管。
///
/// 本文件里每一条结论都由下面三条规则算出，界面上会把推导行一并列出来，可以逐条核对：
///
/// 1. **定位**：所问之事对到命盘的哪一宫（财→财帛、事业→官禄、感情→夫妻、健康→疾厄、
///    学业→父母、出行→迁移、寻物→田宅、综合→命宫），再看这一宫是不是当前大限宫、流年命宫。
/// 2. **五行**：起课时宫的五行 与 五行局的五行 论生克 —— 谁生谁、谁克谁，决定这件事是借力还是耗力。
/// 3. **四化**：生年四化落在当前大限宫的星（禄/权/科/忌），决定这段十年的底色；
///    流年四化落在事宫或命宫的星，决定今年的力度。
///
/// 三条合起来，再与三法合断的判语相参：**两处同向才说重话**，一处不顺就指出在哪一处、怎么避。
struct ZiweiInsight {
    struct Row: Identifiable {
        let id = UUID()
        let label: String
        let value: String
    }

    /// 与卦相参后的一句话
    let headline: String
    /// 命盘这一层的白话解读
    let narrative: String
    /// 推导明细，逐条可核对
    let rows: [Row]

    /// 相参三条：卦与命盘对上的地方，事实包直接引这三行
    let positionNote: String
    let wuXingLine: String
    let transformLine: String
    let annualLine: String

    let yearName: String
    let xuSui: Int
    let decadalRange: String
    let decadalPalace: String
    let matterPalace: String
}

extension ZiweiInsight {

    /// 所问之事在命盘里由哪一宫主管
    static func matterPalaceName(for category: QuestionCategory) -> String {
        switch category {
        case .wealth: return "财帛"
        case .career: return "官禄"
        case .love: return "夫妻"
        case .health: return "疾厄"
        case .travel: return "迁移"
        case .study: return "父母"
        case .lost: return "田宅"
        case .general: return "命宫"
        }
    }

    /// 所问之事对到命盘宫位的说明
    static func matterReason(for category: QuestionCategory) -> String {
        switch category {
        case .wealth: return "钱的事看财帛"
        case .career: return "事业看官禄"
        case .love: return "感情看夫妻"
        case .health: return "身体看病疾"
        case .travel: return "出行看迁移"
        case .study: return "读书文书看父母"
        case .lost: return "失物看田宅"
        case .general: return "泛问以命宫为主"
        }
    }

    private static let generates: [String: String] = [
        "木": "火", "火": "土", "土": "金", "金": "水", "水": "木"
    ]
    private static let overcomes: [String: String] = [
        "木": "土", "土": "水", "水": "火", "火": "金", "金": "木"
    ]

    /// 起课时宫五行 与 命局五行 的关系
    private static func wuXingNote(shi: String, ju: String) -> (text: String, flow: Int) {
        if shi == ju {
            return ("卦气与时宫同属\(shi)，与你的\(ju)局同气，按自己的节奏走即可。", 0)
        }
        if generates[shi] == ju {
            return ("时宫属\(shi)，\(shi)生\(ju)，正生到你的\(ju)局上 —— 外力是来帮你的。", 1)
        }
        if generates[ju] == shi {
            return ("时宫属\(shi)，你的\(ju)局生\(shi)，得你先出力，事才肯动。", -1)
        }
        if overcomes[shi] == ju {
            return ("时宫属\(shi)，\(shi)克\(ju)，压在\(ju)局上 —— 眼前这一下是逆着来的。", -1)
        }
        if overcomes[ju] == shi {
            return ("时宫属\(shi)，你的\(ju)局克\(shi)，事情再大也压得住，关键在你肯不肯出手。", 1)
        }
        return ("时宫属\(shi)，与\(ju)局无直接生克，看事情的本身。", 0)
    }

    /// 主函数。返回 nil 表示这一课配不上命盘（生辰不完整）
    static func make(reading: QiguaReading, natal: NatalChart) -> ZiweiInsight? {
        // 命卦相参以**起课那一刻**为准，不用「现在」—— 同一课永远同一结果
        guard let annual = natal.annual(at: reading.moment.instant) else { return nil }
        let chart = natal.chart

        let decadalIndex = annual.decadalIndex
        let decadalName = decadalIndex >= 0 ? chart.palaceName(at: decadalIndex) : "—"
        let decadalStars = decadalIndex >= 0 ? natal.stars(at: decadalIndex).stars : []
        let decadalRange = annual.decadalStart >= 0
            ? "\(annual.decadalStart)–\(annual.decadalStart + 9) 岁"
            : "—"

        // ── 一、定位：所问之事落在哪一宫 ──
        let matterName = matterPalaceName(for: reading.category)
        let matterOffset = ZiweiConst.palaceNames.firstIndex(of: matterName) ?? 0
        let matterIndex = ZiweiEngine.fixIndex(chart.soulIndex + matterOffset)
        let matterStars = natal.stars(at: matterIndex)
        let matterIsDecadal = decadalIndex == matterIndex
        let matterIsAnnual = annual.soulIndex == matterIndex
        let matterIsSoul = matterIndex == chart.soulIndex

        // ── 二、五行：起课时宫 与 五行局 ──
        let shiWuXing = reading.xiaoliuren.hour.wuXing
        let juWuXing = natal.bureauWuXing
        let wuXing = wuXingNote(shi: shiWuXing, ju: juWuXing)

        // ── 三、四化 ──
        let kinds = ["禄", "权", "科", "忌"]
        var natalTransformNote = "生年四化没落在这段大限的主星上，这十年没有额外加成，看宫位本身。"
        if decadalIndex >= 0 {
            let t = natal.transformations(at: decadalIndex)
            if !t.isEmpty {
                let parts = t.map { "\($0.star)化\($0.kind)" }.joined(separator: "、")
                let good = t.contains { $0.kind == "禄" || $0.kind == "权" || $0.kind == "科" }
                let bad = t.contains { $0.kind == "忌" }
                if good && bad {
                    natalTransformNote = "生年四化里 \(parts) 都落在这段大限上 —— 这一段有事可为，也有一处要格外费心（化忌那一头）。"
                } else if bad {
                    natalTransformNote = "生年四化里 \(parts) 落在这段大限上 —— 这十年这一宫是要磨的地方。"
                } else {
                    natalTransformNote = "生年四化里 \(parts) 落在这段大限上 —— 这一段是有资粮的十年。"
                }
            }
        }

        var annualHits: [String] = []
        for (k, starIndex) in annual.fourTransformations.enumerated() {
            let star = ZiweiConst.allStars[starIndex]
            guard let starPalace = starPalaceIndex(of: star, in: chart) else { continue }
            if starPalace == matterIndex || starPalace == chart.soulIndex {
                annualHits.append("\(star)化\(kinds[k])入\(ZiweiConst.palaceLabel(chart.palaceName(at: starPalace)))")
            }
        }
        let annualScope = matterName == "命宫"
            ? "命宫"
            : "\(ZiweiConst.palaceLabel(matterName))与命宫"
        let annualNote = annualHits.isEmpty
            ? "今年的流年四化没有落到\(annualScope)上 —— 今年不是这件事的主要舞台。"
            : "今年流年四化落在这里：\(annualHits.joined(separator: "、")) —— 今年的力度就在这里。"

        // ── 四、与卦相参 ──
        let verdictLevel: String
        switch reading.fusion.verdict {
        case "大吉", "吉": verdictLevel = "吉"
        case "凶", "大凶": verdictLevel = "凶"
        default: verdictLevel = "平"
        }

        let matterPositionNote: String
        if matterIsDecadal && matterIsAnnual {
            matterPositionNote = "\(ZiweiConst.palaceLabel(matterName))既是这十年的大限宫，又是今年的流年命宫 —— 这件事正落在你现在的正位上，躲不开，也是这几年的主线。"
        } else if matterIsDecadal {
            matterPositionNote = "\(ZiweiConst.palaceLabel(matterName))正是这十年的大限宫 —— 这件事是这十年的主线，不是一时起意。"
        } else if matterIsAnnual {
            matterPositionNote = "\(ZiweiConst.palaceLabel(matterName))是今年的流年命宫 —— 今年这件事被推到台前，主动权在你手上。"
        } else if matterIsSoul {
            matterPositionNote = "这件事正落在你的命宫上 —— 与你的本性绑得很紧，成不成都会牵动你自己。"
        } else {
            matterPositionNote = "\(ZiweiConst.palaceLabel(matterName))不在当前大限与流年的正位上 —— 这件事是支线，成不必喜，败不必伤。"
        }

        let headline: String
        switch (verdictLevel, wuXing.flow) {
        case ("吉", 1): headline = "卦与命同向，可以推。"
        case ("吉", 0): headline = "卦吉、命盘不挡，按部就班即可。"
        case ("吉", _): headline = "方向是对的，但要吃你自己的力气 —— 借人、借时机，别硬扛。"
        case ("平", 1): headline = "卦未定，命盘这一头有余地，先动半步试水。"
        case ("平", 0): headline = "两处都不急，等一个明确信号再动。"
        case ("平", _): headline = "卦未定而命盘在耗你，宜缓不宜急。"
        case ("凶", 1): headline = "卦上不利，命盘还有底子 —— 不必判死，换做法、换个时候再谈。"
        case ("凶", 0): headline = "卦上不利，命盘也帮不上忙，先守住手里的。"
        default: headline = "两处都不顺，这件事此刻不要硬推。"
        }

        // ── 五、说人话 ──
        let decadalDesc = decadalIndex >= 0
            ? "你现在走的是 \(annual.xuSui) 岁虚岁，落在\(ZiweiConst.palaceLabel(decadalName))这十年（\(decadalRange)）\(decadalStars.isEmpty ? "" : "，主星是\(decadalStars.joined(separator: "、"))")。"
            : "现在的岁数已经走出这盘大限表，按流年看。"
        let soulDesc = natal.soulStars.isEmpty
            ? "命宫无主星，借对宫来看。"
            : "你的命宫主星是\(natal.soulStars.joined(separator: "、"))。"
        let narrative = """
        这盘是\(natal.fiveElementsName)，\(soulDesc)
        \(decadalDesc)

        \(matterPositionNote)
        \(wuXing.text)\(natalTransformNote)\(annualNote)
        """

        let rows: [Row] = [
            Row(label: "本命", value: "\(natal.profile.isFemale ? "坤造" : "乾造") · \(ZiweiConst.palaceLabel(chart.palaceName(at: chart.soulIndex)))\(natal.soulStars.isEmpty ? "" : " · \(natal.soulStars.joined(separator: "、"))") · \(natal.fiveElementsName)"),
            Row(label: "岁运", value: "虚岁 \(annual.xuSui) · \(annual.yearName)年 · 大限\(ZiweiConst.palaceLabel(decadalName))（\(decadalRange)）\(decadalStars.isEmpty ? "" : " · \(decadalStars.joined(separator: "、"))")"),
            Row(label: "流年", value: "流年命宫\(ZiweiConst.palaceLabel(chart.palaceName(at: annual.soulIndex))) · 流年四化 \(zip(annual.fourTransformations, kinds).map { ZiweiConst.allStars[$0.0] + "化" + $0.1 }.joined(separator: "、"))"),
            Row(label: "所问", value: "\(ZiweiConst.palaceLabel(matterName))\(matterStars.stars.isEmpty ? "" : " · \(matterStars.stars.joined(separator: "、"))")\(matterStars.borrowed ? "（空宫借对宫）" : "") · \(matterReason(for: reading.category))"),
            Row(label: "五行", value: "时宫\(shiWuXing) · \(juWuXing)局\(juWuXing) · \(wuXing.flow > 0 ? "得助" : (wuXing.flow < 0 ? "耗力" : "同气"))"),
            Row(label: "相参", value: headline)
        ]

        return ZiweiInsight(headline: headline, narrative: narrative, rows: rows,
                            positionNote: matterPositionNote, wuXingLine: wuXing.text,
                            transformLine: natalTransformNote, annualLine: annualNote,
                            yearName: annual.yearName, xuSui: annual.xuSui,
                            decadalRange: decadalRange, decadalPalace: decadalName,
                            matterPalace: matterName)
    }

    /// 某颗星（十四主星之一）落在哪一宫
    private static func starPalaceIndex(of starName: String, in chart: ZiweiChart) -> Int? {
        if let starIndex = ZiweiConst.majorStars.firstIndex(of: starName) {
            let p = chart.starPalaces[starIndex]
            return p >= 0 ? p : nil
        }
        if let miscIndex = ZiweiConst.miscStars.firstIndex(of: starName) {
            let p = chart.miscStarPalace[miscIndex]
            return p >= 0 ? p : nil
        }
        return nil
    }
}
