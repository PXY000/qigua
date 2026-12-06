import Foundation
import QiguaCore
import LifaCore

/// 白话解读。
///
/// 这是**离线模板**路径：结论由 QiguaCore 算定，这里只负责把结论讲成人话。
/// 接上大模型之后，模型拿到的就是同一份事实包，只做语言润色，不改吉凶。
enum Narrative {

    struct Section: Identifiable {
        let id = UUID()
        let title: String
        let body: String
    }

    private static let scenes = [
        "你正站在一块稳当地面上，脚下的路是实的，只是眼下不用急着迈步。",
        "你陷在一团没扯清的线里，越用力，反而缠得越紧。",
        "好消息其实已经在路上，比你预想的要快。",
        "这段路上有火气，话说急了容易烧到自己。",
        "身边是有人愿意搭把手的，路本身是通的。",
        "你追的这件事有点像抓影子——看着有，抓起来是空的。",
        "身上带着伤还得赶路，先治伤，再谈走多远。",
        "被身边的人和事牵着走，放不下，也走不开。",
        "这条路不必自己开，前面有人在等你，去求那个人。"
    ]

    private static let advice: [String: [String]] = [
        "大吉": ["趁热打铁，今天就把最关键的那一步落实。",
                "把口头上的约定变成实际动作（转账、签字、见面）。",
                "别在这时候犹豫，机会窗口不长。"],
        "吉": ["按计划推进，不必反复权衡。",
              "把该问的人问清楚，把该做的准备做足。",
              "留意应期，回音来了要接得住。"],
        "平": ["先看清再动，先把条件补齐，不要靠赌。",
              "催没有用，留一手、留退路。",
              "这件事可以放一放，先做别的，让它自己浮出答案。"],
        "凶": ["先停手，把损失控制住，不要再投入新的钱和精力。",
              "换个方向，或者换个人来办。",
              "把话讲明白、把账目留痕，避免口舌。"],
        "大凶": ["果断放下，不要再追。",
                "把时间与钱挪到别的选项上。",
                "此时不动，就是最好的动作。"]
    ]

    private static let categoryTip: [QuestionCategory: String] = [
        .wealth: "钱的事宜先算清账，再谈进项。",
        .career: "事业上的事，重点是关系与时序，不是能力。",
        .love: "感情上的事，看对方有没有实际动作，别只听说法。",
        .health: "身体的信号别靠卦，尽快去做正规检查。",
        .travel: "出行的事，把证件、时间、联系人确认两遍再出发。",
        .study: "学业文书靠积累，临场前把该交的东西交齐。",
        .lost: "丢的东西先想最后放的位置，再问人。",
        .general: "先明确自己真正要的是什么，再决定动还是等。"
    ]

    static func sections(for r: QiguaReading, anchor: TimingAnchor) -> [Section] {
        let f = r.fusion
        let h = r.xiaoliuren.hour
        let me = r.meihua
        let y = r.yongShen

        var out: [Section] = []

        out.append(Section(title: "一句话", body: f.headline))

        // 局面
        let asked = r.category.name
        var scene: String
        if r.method == .coins, let yao = r.yaogua {
            scene = "以手摇六爻起卦，摇成「\(yao.ben.name)」"
            if yao.bian.name != yao.ben.name { scene += "，变为「\(yao.bian.name)」" }
            scene += "；起卦之时 \(r.moment.lunar.monthName)\(r.moment.lunar.dayName)、\(r.moment.hourBranchName)时。"
        } else {
            scene = r.moment.lunar.monthName + r.moment.lunar.dayName + "、" + r.moment.hourBranchName + "时起课。"
        }
        scene += "时宫落「\(h.name)」，"
        if !h.spirit.isEmpty { scene += "临\(h.spirit)，" }
        scene += "五行属\(h.wuXing)，应\(h.direction)。"
        scene += "打个比方：" + scenes[min(max(r.xiaoliuren.hourIndex, 0), scenes.count - 1)]
        scene += "\n（本次按「\(asked)」取用神 \(r.category.yongShen)。）"
        out.append(Section(title: "你现在的局面", body: scene))

        // 卦意：经文在这里解释「这是什么局面」
        if let benText = HexagramTexts.text(for: r.meihua.ben) {
            var jie = "本卦「\(r.meihua.ben.name)」——\(benText.gist)"
            jie += "\n《象》曰：\(benText.image)"
            if r.meihua.bian.name != r.meihua.ben.name,
               let bianText = HexagramTexts.text(for: r.meihua.bian) {
                jie += "\n\(movingNote(r))，变为「\(r.meihua.bian.name)」——\(bianText.gist)"
            }
            if let pattern = r.fusion.patternNote { jie += "\n" + pattern }
            out.append(Section(title: "卦意", body: jie))
        }

        // 各自看到什么
        let detail = """
        小六壬看势：时宫\(h.name)（\(h.direction)），\(h.level)。\(h.verse)
        梅花看变：本卦\(me.ben.name)，体\(me.ti)\(me.tiWuXing)、用\(me.yong)\(me.yongWuXing)，\(me.relation.text)\(HexagramTexts.text(for: me.ben).map { "卦辞云：「\($0.judgment)」" } ?? "")
        纳甲看细：\(r.najia.palace)宫，\(r.najia.shiYao)爻持世。用神取\(r.category.yongShen)，落\(y.position)爻\(y.branchName)（\(y.wuXing)），临\(y.liuShen)，\(y.isKong ? "逢旬空，力量没有落实" : "不落空亡，力量有根")。
        """
        out.append(Section(title: "各自看到什么", body: detail))

        // 怎么办：经文在这里给出「该怎么做」，而不是重复放之四海皆准的套话
        let tips = advice[f.verdict] ?? advice["平"]!
        var todo = tips.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        if r.meihua.bian.name != r.meihua.ben.name,
           let bianText = HexagramTexts.text(for: r.meihua.bian) {
            todo += "\n\n去向：「\(r.meihua.bian.name)」——\(bianText.gist)"
        }
        if let tip = categoryTip[r.category], !tip.isEmpty {
            todo += "\n" + tip
        }
        out.append(Section(title: "怎么办", body: todo))

        // 应期只留应期锚这一套口径：远近三层同取一支，再对到命盘的大限流年
        out.append(Section(title: "应期", body: anchor.narrative))

        return out
    }

    /// 动爻的说法：一爻动说位次，多爻动一并列出，无动爻说明安静
    private static func movingNote(_ r: QiguaReading) -> String {
        let names = ["初", "二", "三", "四", "五", "上"]
        let lines = r.meihua.movingLines
        if lines.isEmpty { return "六爻安静" }
        if lines.count == 1 { return "\(names[lines[0] - 1])爻动" }
        return lines.map { names[$0 - 1] }.joined(separator: "、") + "爻俱动"
    }
}
