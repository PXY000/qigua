import Foundation
import LifaCore
import QiguaCore
import ZiweiCore

/// 事实包。
///
/// 发给大模型的**唯一**依据：本机已经算定的卦象结构与命盘结论。
/// 里面没有出生年月日时、没有姓名，模型拿不到也就无从泄露。
/// 模型只被允许把这份事实写成白话，不许改判语、不许改应期、不许另起一卦。
enum QiguaFactPack {

    static func text(reading: QiguaReading,
                     question: String,
                     natal: NatalChart?,
                     insight: ZiweiInsight?,
                     anchor: TimingAnchor?) -> String {
        var parts: [String] = []
        parts.append(header(reading: reading, question: question))
        parts.append(shi(reading))
        parts.append(bian(reading))
        parts.append(xi(reading))
        parts.append(fusion(reading))
        parts.append(timing(anchor, fallback: reading.fusion.timing))
        if let natal, let insight {
            parts.append(ming(reading: reading, natal: natal, insight: insight))
        }
        return parts.joined(separator: "\n\n")
    }

    // MARK: 各段

    private static func header(reading: QiguaReading, question: String) -> String {
        let m = reading.moment
        let asked = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let rules = reading.xiaoliuren.ruleset == .nine ? "九宫完整版" : "六宫通行本"
        return """
        【所问】\(asked.isEmpty ? "未写明具体问题，按\(reading.category.name)类泛问" : asked)
        【类别】\(reading.category.name)（断卦取用神、命盘取宫位都按这一类）
        【起课】\(m.civilYear)年\(m.civilMonth)月\(m.civilDay)日 \(String(format: "%02d:%02d", m.hour, m.minute))（东八区）· 农历\(m.lunar.year)年\(m.lunar.monthName)\(m.lunar.dayName) · \(m.hourBranchName)时
        【起卦】\(reading.method == .coins ? "手动摇卦（三枚铜钱六爻）" : "时刻起课")· 掌诀\(rules) · 四柱\(m.pillars.description) · 旬空\(GanZhi.branches[m.xunKong.0])\(GanZhi.branches[m.xunKong.1])
        """
    }

    private static func shi(_ reading: QiguaReading) -> String {
        let x = reading.xiaoliuren
        func line(_ role: String, _ p: XiaoliurenPalace) -> String {
            var bits: [String?] = ["\(role)：\(p.name)", p.direction.isEmpty ? nil : p.direction,
                                   p.wuXing.isEmpty ? nil : "属\(p.wuXing)", p.level]
            if !p.spirit.isEmpty { bits.append("临\(p.spirit)") }
            if !p.numbers.isEmpty { bits.append("数\(p.numbers)") }
            return bits.compactMap { $0 }.joined(separator: " · ") + " —— \(p.verse)"
        }
        return """
        【势 · 小六壬】月上起日、日上起时，共行\(x.steps)步
        \(line("月宫（缘起）", x.month))
        \(line("日宫（事体）", x.day))
        \(line("时宫（结果）", x.hour))
        势：\(reading.fusion.shi)
        """
    }

    private static func bian(_ reading: QiguaReading) -> String {
        let mei = reading.meihua
        let moving = mei.movingLines.isEmpty ? "六爻安静" : mei.movingLines.map { "第\($0)爻" }.joined(separator: "、") + "动"
        return """
        【变 · 梅花易数】时间起卦，体用生克定过程
        本卦：\(mei.ben.name)（上\(mei.ben.upperName)下\(mei.ben.lowerName)）→ 互卦：\(mei.hu.name) → 变卦：\(mei.bian.name)
        体卦：\(mei.ti)（\(mei.tiWuXing)）· 用卦：\(mei.yong)（\(mei.yongWuXing)）· \(moving)
        体用：\(mei.relation.text)
        变：\(reading.fusion.bian)
        """
    }

    private static func xi(_ reading: QiguaReading) -> String {
        let yong = reading.yongShen
        let najia = reading.najia
        var bits = ["用神：\(yong.liuQin)", "\(yong.position)爻", yong.branchName, yong.wuXing]
        if !yong.liuShen.isEmpty { bits.append("临\(yong.liuShen)") }
        bits.append(yong.isMoving ? "发动" : "安静")
        if yong.isKong { bits.append("逢旬空") }
        if let changed = yong.changedBranchName { bits.append("化\(changed)") }
        return """
        【细 · 纳甲六爻】京房八宫装卦，取用神定条件
        卦宫：\(najia.palace)（\(najia.palaceWuXing)）· 世爻\(najia.shiYao)爻 · 应爻\(najia.yingYao)爻
        本卦：\(reading.meihua.ben.name) · 变卦：\(reading.meihua.bian.name)
        用神（\(reading.category.name)）：\(bits.joined(separator: " · "))
        细：\(reading.fusion.xi)
        """
    }

    private static func fusion(_ reading: QiguaReading) -> String {
        var lines = [
            "【三法合断】势\(reading.fusion.shi) · 变\(reading.fusion.bian) · 细\(reading.fusion.xi)",
            "判语：\(reading.fusion.verdict)",
            "一句话：\(reading.fusion.headline)",
            "卦象：\(reading.fusion.guaNote)"
        ]
        if let pattern = reading.fusion.patternNote { lines.append("格局：\(pattern)") }
        lines.append("裁决原则：势定方向、变定过程、细定条件；以势为主，变与细只作修正，不取平均。")
        return lines.joined(separator: "\n")
    }

    private static func ming(reading: QiguaReading, natal: NatalChart, insight: ZiweiInsight) -> String {
        // rows 里的「本命」行带性别（乾造/坤造），会反推生辰，事实包里一律不要
        let row = Dictionary(uniqueKeysWithValues: insight.rows.map { ($0.label, $0.value) })
        var lines: [String] = [
            "【命盘 · 紫微三合派】以下是本机算好的结论，不含出生年月日时",
            "五行局：\(natal.fiveElementsName) · 命宫：\(ZiweiConst.palaceLabel(natal.chart.palaceName(at: natal.chart.soulIndex)))\(natal.soulStars.isEmpty ? "（空宫借对宫）" : " · 主星\(natal.soulStars.joined(separator: "、"))")",
            "岁运：\(row["岁运"] ?? "")",
            "流年：\(row["流年"] ?? "")",
            "所问：\(row["所问"] ?? "")",
            "",
            "【命卦相参】卦与命盘对上的三条，「合起来」那句是最终口径 —— 只能展开讲，不许改成别的结论",
            "落位：\(insight.positionNote)",
            "五行：\(insight.wuXingLine)",
            "四化：\(insight.transformLine)\(insight.annualLine)",
            "合起来：\(insight.headline)"
        ]
        return lines.joined(separator: "\n")
    }

    /// 应期锚：卦的时间坐标 → 日 / 月 / 年三层，再对到命盘的大限与流年
    private static func timing(_ anchor: TimingAnchor?, fallback: String) -> String {
        guard let anchor else { return "【应期】\(fallback)" }
        var lines = [
            "【应期锚】把卦的应期钉到时间轴上，只做换算与对照，不改吉凶",
            anchor.headline
        ]
        for row in anchor.rows { lines.append("\(row.label)：\(row.value)") }
        lines.append("口径：应期有远近，近应日、中应月、远应年，取的是同一个地支；年按农历年（正月初一换年），与命盘同口径。")
        return lines.joined(separator: "\n")
    }
}
