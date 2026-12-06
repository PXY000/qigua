import Foundation
import QiguaCore
import LifaCore

/*
 起卦三法全量对照：Swift 实现 vs JS 原型引擎
 用法：qigua-verify <qigua-gua.tsv|qigua-najia.tsv>
*/

let args = CommandLine.arguments
guard args.count >= 2 else {
    FileHandle.standardError.write("用法: qigua-verify <golden.tsv>\n".data(using: .utf8)!)
    exit(2)
}
let path = args[1]
guard let content = try? String(contentsOfFile: path, encoding: .utf8) else {
    FileHandle.standardError.write("读不到文件：\(path)\n".data(using: .utf8)!)
    exit(2)
}
let isNajia = path.contains("najia")
let isXiaoliuren = path.contains("xlr")

var total = 0, mismatch = 0, compared = 0, malformed = 0
var fieldErrors: [String: Int] = [:]
var examples: [String] = []
let started = Date()

let wuXingNames = ["金", "木", "水", "火", "土"]

func nums(_ s: Substring) -> [Int] {
    s.split(separator: ",").compactMap { Int($0) }
}

for rawLine in content.split(separator: "\n", omittingEmptySubsequences: true) {
    if rawLine.hasPrefix("#") { continue }
    let f = rawLine.split(separator: "\t", omittingEmptySubsequences: false)
    var errors: [String] = []
    func check(_ name: String, _ mine: Int, _ theirs: Int) {
        compared += 1
        if mine != theirs {
            fieldErrors[name, default: 0] += 1
            errors.append("\(name): 本实现 \(mine) ≠ 基准 \(theirs)")
        }
    }

    if isXiaoliuren {
        guard f.count >= 7,
              let rule = Int(f[0]), let m = Int(f[1]), let d = Int(f[2]), let h = Int(f[3]) else {
            malformed += 1; continue
        }
        total += 1
        let ruleset: XiaoliurenRuleset = rule == 0 ? .nine : .six
        let xlr = Xiaoliuren.cast(lunarMonth: m, lunarDay: d, hourBranch: h, ruleset: ruleset)
        check("月宫", xlr.monthIndex, Int(f[4])!)
        check("日宫", xlr.dayIndex, Int(f[5])!)
        check("时宫", xlr.hourIndex, Int(f[6])!)
    } else if !isNajia {
        guard f.count >= 14,
              let yb = Int(f[0]), let m = Int(f[1]), let d = Int(f[2]), let h = Int(f[3]) else {
            malformed += 1; continue
        }
        total += 1

        // 梅花
        let mei = Meihua.cast(yearBranch: yb, lunarMonth: m, lunarDay: d, hourBranch: h)
        check("本卦上卦", mei.ben.upper, Int(f[4])!)
        check("本卦下卦", mei.ben.lower, Int(f[5])!)
        check("动爻", mei.movingLine, Int(f[6])!)
        check("体卦", GuaTables.trigrams.firstIndex { $0.name == mei.ti } ?? -1, Int(f[7])!)
        check("用卦", GuaTables.trigrams.firstIndex { $0.name == mei.yong } ?? -1, Int(f[8])!)
        check("体用关系", mei.relation.code, Int(f[9])!)
        check("互卦上卦", mei.hu.upper, Int(f[10])!)
        check("互卦下卦", mei.hu.lower, Int(f[11])!)
        check("变卦上卦", mei.bian.upper, Int(f[12])!)
        check("变卦下卦", mei.bian.lower, Int(f[13])!)
    } else {
        guard f.count >= 20,
              let up = Int(f[0]), let lo = Int(f[1]), let mv = Int(f[2]),
              let stem = Int(f[3]), let xun = Int(f[4]) else { malformed += 1; continue }
        total += 1
        let z = (xun * 10) % 12
        let kong = [(z + 10) % 12, (z + 11) % 12]
        let gua = Hexagram(upper: up, lower: lo)
        let pair = Najia.zhuangWithChanged(ben: gua, movingLine: mv, dayStem: stem, xunKong: kong)

        check("宫", GuaTables.trigrams.firstIndex { $0.name == pair.ben.palace } ?? -1, Int(f[5])!)
        check("宫五行", wuXingNames.firstIndex(of: pair.ben.palaceWuXing) ?? -1, Int(f[6])!)
        check("世爻", pair.ben.shiYao, Int(f[7])!)
        check("应爻", pair.ben.yingYao, Int(f[8])!)

        let shen = nums(f[9]), qin = nums(f[10]), zhi = nums(f[11]), yang = nums(f[12])
        let shiying = nums(f[13]), isEmpty = nums(f[14]), moving = nums(f[15])
        let liuQinNames = ["兄弟", "子孙", "妻财", "官鬼", "父母"]
        if shen.count == 6 && qin.count == 6 {
            for i in 0..<6 {
                let r = pair.ben.lines[i]
                check("六神·第\(i + 1)爻", GuaTables.liuShen.firstIndex(of: r.liuShen) ?? -1, shen[i])
                check("六亲·第\(i + 1)爻", liuQinNames.firstIndex(of: r.liuQin) ?? -1, qin[i])
                check("地支·第\(i + 1)爻", r.branch, zhi[i])
                check("阴阳·第\(i + 1)爻", r.isYang ? 1 : 0, yang[i])
                check("世应·第\(i + 1)爻", r.isShi ? 1 : (r.isYing ? 2 : 0), shiying[i])
                check("空亡·第\(i + 1)爻", r.isKong ? 1 : 0, isEmpty[i])
                check("动爻·第\(i + 1)爻", r.isMoving ? 1 : 0, moving[i])
            }
        } else { malformed += 1 }

        check("变卦世爻", pair.bian.shiYao, Int(f[16])!)
        check("变卦应爻", pair.bian.yingYao, Int(f[17])!)
        let bianLine = pair.bian.lines[mv - 1]
        check("变爻地支", bianLine.branch, Int(f[18])!)
        check("变爻六亲", liuQinNames.firstIndex(of: bianLine.liuQin) ?? -1, Int(f[19])!)
    }

    if !errors.isEmpty {
        mismatch += 1
        if examples.count < 12 {
            examples.append("  " + f.prefix(isNajia ? 5 : 4).joined(separator: " ") + "\n"
                + errors.prefix(6).map { "      · " + $0 }.joined(separator: "\n"))
        }
    }
}

let elapsed = Date().timeIntervalSince(started)
let name = (path as NSString).lastPathComponent
print("")
print("════════════════════════════════════════════════════")
print("起卦对照 · \(name)（基准：JS 原型引擎）")
print("════════════════════════════════════════════════════")
print(String(format: "对照卦例：%d 条 · 耗时 %.1f 秒", total, elapsed))
print(String(format: "逐字段比对：%d 项", compared))
print(String(format: "完全一致：%d 条（%.4f%%）", total - mismatch,
             Double(total - mismatch) / Double(max(total, 1)) * 100))
print(String(format: "存在差异：%d 条", mismatch))
if malformed > 0 { print("格式异常行：\(malformed)") }
if !fieldErrors.isEmpty {
    print("\n按字段统计差异：")
    for (k, v) in fieldErrors.sorted(by: { $0.value > $1.value }).prefix(12) {
        print(String(format: "  %-16@ %d", k as NSString, v))
    }
    print("\n差异示例：")
    examples.forEach { print($0) }
} else {
    if isNajia {
        print("\n逐条一致：宫 · 宫五行 · 世应 · 六爻的六神 / 六亲 / 地支 / 阴阳 / 世应 / 空亡 / 动爻 · 变卦世应与变爻")
    } else if isXiaoliuren {
        print("\n逐条一致：九宫与六宫两套规则的月宫 · 日宫 · 时宫")
    } else {
        print("\n逐条一致：本卦 · 动爻 · 体用关系 · 互卦 · 变卦")
    }
}

exit(mismatch == 0 ? 0 : 1)
