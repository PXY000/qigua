import Foundation
import LifaCore

/// 三法合断的结果
public struct QiguaReading: Sendable {
    public let moment: LifaMoment
    public let category: QuestionCategory
    /// 这一课是怎么起的
    public let method: CastMethod
    /// 手摇所得；时刻起课为 nil
    public let yaogua: Yaogua?
    public let xiaoliuren: XiaoliurenResult
    public let meihua: MeihuaResult
    public let najia: NajiaResult
    public let changed: NajiaResult
    public let yongShen: NajiaLine
    public let fusion: Fusion
}

/// 合断：势（小六壬）定方向、变（梅花）定过程、细（纳甲）定条件
public struct Fusion: Sendable {
    public let shi: String      // 吉 / 平 / 凶
    public let bian: String
    public let xi: String
    public let verdict: String  // 大吉 / 吉 / 平 / 凶 / 大凶
    public let headline: String
    public let timing: String
    public let timingShort: String
    /// 卦象一句话：「本卦」之「变卦」 · N 爻动
    public let guaNote: String
    /// 静卦 / 独静 / 全动等特殊格局的说明
    public let patternNote: String?
    public let movingCount: Int
}

public enum Qigua {

    /// 时刻起课并三法合断
    public static func reading(moment: LifaMoment,
                               category: QuestionCategory,
                               ruleset: XiaoliurenRuleset = .nine) -> QiguaReading {
        let lunar = moment.lunar

        // 一、小六壬定势
        let xlr = Xiaoliuren.cast(lunarMonth: lunar.month,
                                  lunarDay: lunar.day,
                                  hourBranch: moment.hourBranch,
                                  ruleset: ruleset)

        // 二、梅花定变
        let mei = Meihua.cast(yearBranch: moment.pillars.year.branch,
                              lunarMonth: lunar.month,
                              lunarDay: lunar.day,
                              hourBranch: moment.hourBranch)

        // 三、纳甲定细
        let pair = Najia.zhuangWithChanged(ben: mei.ben, movingLines: mei.movingLines,
                                           dayStem: moment.pillars.day.stem,
                                           xunKong: [moment.xunKong.0, moment.xunKong.1])
        let yong = pair.ben.yongShen(for: category)

        // 四、合断
        let fusion = fuse(xlr: xlr, mei: mei, yong: yong, category: category, moment: moment)

        return QiguaReading(moment: moment, category: category, method: .time, yaogua: nil,
                            xiaoliuren: xlr, meihua: mei,
                            najia: pair.ben, changed: pair.bian,
                            yongShen: yong, fusion: fusion)
    }

    /// 手摇六爻并三法合断。
    ///
    /// 卦象改由摇卦所得，时刻只用来定四柱（日干定六神、旬空定空亡）。
    /// 小六壬仍按起卦之时取农历月日时，所以「势」不变、卦随手动。
    public static func reading(moment: LifaMoment,
                               category: QuestionCategory,
                               yaogua: Yaogua,
                               ruleset: XiaoliurenRuleset = .nine) -> QiguaReading {
        let lunar = moment.lunar

        // 一、小六壬定势（仍以起卦之时）
        let xlr = Xiaoliuren.cast(lunarMonth: lunar.month,
                                  lunarDay: lunar.day,
                                  hourBranch: moment.hourBranch,
                                  ruleset: ruleset)

        // 二、梅花定变：体用由摇出的卦象分，不再由时间推卦
        let mei = Meihua.compose(upper: yaogua.ben.upper,
                                 lower: yaogua.ben.lower,
                                 movingLines: yaogua.movingLines)

        // 三、纳甲定细
        let pair = Najia.zhuangWithChanged(ben: yaogua.ben, movingLines: yaogua.movingLines,
                                           dayStem: moment.pillars.day.stem,
                                           xunKong: [moment.xunKong.0, moment.xunKong.1])
        let yong = pair.ben.yongShen(for: category)

        // 四、合断
        let fusion = fuse(xlr: xlr, mei: mei, yong: yong, category: category, moment: moment,
                          yaogua: yaogua)

        return QiguaReading(moment: moment, category: category, method: .coins, yaogua: yaogua,
                            xiaoliuren: xlr, meihua: mei,
                            najia: pair.ben, changed: pair.bian,
                            yongShen: yong, fusion: fusion)
    }

    // MARK: - 合断规则

    static func level(_ s: String) -> String {
        switch s {
        case "大吉", "吉", "小吉": return "吉"
        case "凶", "大凶": return "凶"
        default: return "平"
        }
    }

    /// 27 条裁决表。以势为主，变与细只作修正；三法同向时才下重话。
    static let verdictTable: [String: (String, String)] = [
        "吉|吉|吉": ("大吉", "势头正旺，条件也齐，这件事可以推进。"),
        "吉|吉|平": ("吉", "方向对、条件基本够，按部就班就能成。"),
        "吉|吉|凶": ("吉", "方向是对的，但眼下的条件还没到位，先别急着定局。"),
        "吉|平|吉": ("吉", "大体顺遂，中间会有一两次反复，稳着走能到。"),
        "吉|平|平": ("吉", "顺中有小波折，属于正常范围，不必多虑。"),
        "吉|平|凶": ("平", "开头顺，越往后越费劲，宜早留退路。"),
        "吉|凶|吉": ("平", "事情本身不错，但照现在的做法容易中途出岔子。"),
        "吉|凶|平": ("平", "方向没问题，过程容易起争执或有反复，换个做法再上。"),
        "吉|凶|凶": ("平", "看着顺，实际容易翻车，务必留后手、别加码。"),
        "平|吉|吉": ("吉", "这件事急不来，借人的力、等时机成熟再动，反而成得快。"),
        "平|吉|平": ("平", "不急不坏，把时间拉长，慢慢推。"),
        "平|吉|凶": ("平", "有人愿意帮，但条件未齐，先铺路，别急着要结果。"),
        "平|平|吉": ("平", "不温不火，按规矩办、照流程走，能成。"),
        "平|平|平": ("平", "没有明显吉凶，是时机未到，等着比动着好。"),
        "平|平|凶": ("平", "停在原地，条件不足，硬推没有好处。"),
        "平|凶|吉": ("平", "会碰到阻力，但手上的本钱还在，扛得过去。"),
        "平|凶|平": ("平", "有阻力，宜缓图，不宜硬碰。"),
        "平|凶|凶": ("凶", "内外都不配合，此刻不宜强求。"),
        "凶|吉|吉": ("吉", "局面虽不利，但外力和条件都在，换个方法反而解得开。"),
        "凶|吉|平": ("平", "凶中有救，但要靠人、靠时机，不宜独断专行。"),
        "凶|吉|凶": ("凶", "虽有转机，条件不配合，宜止不宜进。"),
        "凶|平|吉": ("平", "眼下不顺，但自身底子还在，稳住就能过。"),
        "凶|平|平": ("凶", "不声不响地往下走，宜收缩、宜守成。"),
        "凶|平|凶": ("凶", "局面对你不利，条件也不够，先停。"),
        "凶|凶|吉": ("凶", "方向不对、做法也不对，唯手里还有点本钱，先改法。"),
        "凶|凶|平": ("凶", "这条路眼下不通，停下来调整，别无谓消耗。"),
        "凶|凶|凶": ("大凶", "三法皆不利，这件事此刻不要再推，止步为上。")
    ]

    /// 细层：用神逢空最弱，临凶神次之，临青龙、或用神发动则其力可用。
    ///
    /// 本层只看旬空、六神与动爻，**未纳入月建日辰旺衰**，所以断细事时留有余地。
    static func xiLevel(_ yong: NajiaLine) -> String {
        if yong.isKong { return "凶" }
        if yong.liuShen == "白虎" || yong.liuShen == "螣蛇" { return "凶" }
        if yong.liuShen == "青龙" { return "吉" }
        if yong.isMoving { return "吉" }
        return "平"
    }

    static func guaNote(movingLines: [Int], ben: Hexagram, bian: Hexagram, yaogua: Yaogua?) -> String {
        guard !movingLines.isEmpty else { return "「\(ben.name)」六爻安静，无变卦。" }
        let moving = ben.name == bian.name
            ? "六爻俱动而复归本象"
            : "「\(bian.name)」"
        let count = movingLines.count
        let countText: String
        if count == 6 { countText = "六爻皆动" }
        else if yaogua != nil { countText = "\(count) 爻动（\(movingLines.map(Self.yaoName).joined(separator: "、"))）" }
        else { countText = "第 \(movingLines[0]) 爻动" }
        return "本卦「\(ben.name)」之\(moving)，\(countText)。"
    }

    static func yaoName(_ position: Int) -> String {
        ["初", "二", "三", "四", "五", "上"][max(1, min(6, position)) - 1]
    }

    static func fuse(xlr: XiaoliurenResult, mei: MeihuaResult, yong: NajiaLine,
                     category: QuestionCategory, moment: LifaMoment,
                     yaogua: Yaogua? = nil, patternNote: String? = nil) -> Fusion {
        let shi = level(xlr.hour.level)
        let bian = level(mei.relation.level)
        let xi = xiLevel(yong)

        let row = verdictTable["\(shi)|\(bian)|\(xi)"] ?? ("平", "时机不明，宜静观其变。")
        let verdict = row.0

        // 应期
        let timing: String
        var timingShort: String
        if yong.isKong {
            let nk = GanZhiCalculator.nextDay(
                fromMillis: moment.instant.timeIntervalSince1970 * 1000,
                branches: [moment.xunKong.0, moment.xunKong.1])
            if let nk {
                let d = Date(timeIntervalSince1970: (nk.millis + 8 * 3_600_000) / 1000)
                var cal = Calendar(identifier: .gregorian)
                cal.timeZone = Lifa.standardTime
                let m = cal.component(.month, from: d)
                let day = cal.component(.day, from: d)
                timing = "用神正逢旬空（\(GanZhi.branches[moment.xunKong.0])\(GanZhi.branches[moment.xunKong.1])），现在推也推不动。最近的填实之日是 \(m)月\(day)日（\(GanZhi.branches[nk.branch])日），约 \(nk.days) 天后——到那时再谈、再推，事半功倍。"
                timingShort = "出空后 · \(m)月\(day)日"
            } else {
                timing = "用神逢旬空，出空之后再看动静。"
                timingShort = "待出空"
            }
        } else if let yaogua, yaogua.isStatic {
            timing = "六爻安静，一时没有动静。先按原样维持，等日月冲动用神，事情才会自己启动。"
            timingShort = "静候其动"
        } else if shi == "吉" {
            let numbers = xlr.hour.numbers.isEmpty ? "" : "应数\(xlr.hour.numbers)，"
            timing = "小六壬\(numbers)多半在数日内见分晓，留意接下来几天的消息与回音。"
            timingShort = xlr.hour.numbers.isEmpty ? "数日内" : "数日内 · 应数\(xlr.hour.numbers)"
        } else if shi == "凶" {
            timing = "眼下不宜设期限，先把损失控制住；等这波势头过去，再议下一步。"
            timingShort = "不宜设期限"
        } else {
            timing = "不急不缓，大约半月到一月之间会有个说法，不必天天盯着。"
            timingShort = "半月到一月"
        }

        let movingLines = yaogua?.movingLines ?? mei.movingLines
        return Fusion(
            shi: shi, bian: bian, xi: xi, verdict: verdict,
            headline: row.1, timing: timing, timingShort: timingShort,
            guaNote: guaNote(movingLines: movingLines, ben: mei.ben, bian: mei.bian, yaogua: yaogua),
            patternNote: patternNote ?? yaogua?.patternNote,
            movingCount: movingLines.count
        )
    }

    public static let disclaimer = "以上内容依传统术数规则推演并由语言模型润色，仅供文化参考与自我梳理，不构成医疗、投资、法律、婚姻等任何专业建议。涉及健康、财务、法律等重大决定，请咨询相应专业人士。"
}
