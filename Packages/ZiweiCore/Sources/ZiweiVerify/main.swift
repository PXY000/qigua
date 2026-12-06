import Foundation
import ZiweiCore

/*
 全量对照：把 Swift 版排盘结果与 iztro 生成的基准数据逐条比对。
 用法：ziwei-verify <golden.tsv>

 基准行格式（制表符分隔）：
   农历年 月 日 时支序 性别 闰月 | 命宫支 身宫支 五行局 紫微宫 天府宫 | 十四主星宫位 | 四化
*/

let args = CommandLine.arguments

// 流年层对照：ziwei-verify --annual <golden.tsv>
if args.count >= 3, args[1] == "--annual" {
    exit(Int32(runAnnualVerify(path: args[2])))
}

guard args.count >= 2 else {
    FileHandle.standardError.write("用法: ziwei-verify <golden.tsv>\n".data(using: .utf8)!)
    exit(2)
}

let path = args[1]
guard let content = try? String(contentsOfFile: path, encoding: .utf8) else {
    FileHandle.standardError.write("读不到文件：\(path)\n".data(using: .utf8)!)
    exit(2)
}

var total = 0
var mismatchCount = 0
var fieldErrors: [String: Int] = [:]
var examples: [String] = []
var comparedFields = 0
var malformedLines = 0

// 分布自检：每颗主星在 12 宫中是否都出现过
var starPalaceSeen = Array(repeating: Set<Int>(), count: 14)

let started = Date()

for rawLine in content.split(separator: "\n", omittingEmptySubsequences: true) {
    if rawLine.hasPrefix("#") { continue }
    let f = rawLine.split(separator: "\t", omittingEmptySubsequences: false)
    guard f.count >= 20 else { malformedLines += 1; continue }

    let input = ZiweiInput(
        lunarYear: Int(f[0])!,
        lunarMonth: Int(f[1])!,
        lunarDay: Int(f[2])!,
        hourBranch: Int(f[3])!,
        isFemale: f[4] == "1",
        isLeapMonth: f[5] == "1"
    )
    let chart = ZiweiEngine.chart(input)
    total += 1

    var lineErrors: [String] = []

    func check(_ name: String, _ mine: Int, _ theirs: Int) {
        if mine != theirs {
            fieldErrors[name, default: 0] += 1
            lineErrors.append("\(name): 本实现 \(mine) ≠ 基准 \(theirs)")
        }
    }

    check("命宫支", chart.soulBranch, Int(f[6])!)
    check("身宫支", ZiweiEngine.fixIndex(chart.bodyIndex + 2, 12), Int(f[7])!)
    check("五行局", chart.fiveElements, Int(f[8])!)
    check("紫微宫", chart.ziweiIndex, Int(f[9])!)
    check("天府宫", chart.tianfuIndex, Int(f[10])!)
    comparedFields += 5

    // 十四主星分布
    let starHex = Array(f[11])
    if starHex.count == 14 {
        for i in 0..<14 {
            let theirs = Int(String(starHex[i]), radix: 16) ?? -1
            check("主星·\(ZiweiConst.majorStars[i])", chart.starPalaces[i], theirs)
            comparedFields += 1
        }
    } else {
        fieldErrors["主星分布·长度", default: 0] += 1
    }

    // 四化
    let sihua = f[12].split(separator: ",").compactMap { Int($0) }
    if sihua.count == 4 {
        for k in 0..<4 where chart.fourTransformations[k] != sihua[k] {
            fieldErrors["四化·\(["禄", "权", "科", "忌"][k])", default: 0] += 1
            lineErrors.append("四化\(["禄", "权", "科", "忌"][k]): 本实现 \(chart.fourTransformations[k]) ≠ 基准 \(sihua[k])")
        }
        comparedFields += 4
    }

    // ── 第二层 ──
    // 十二宫名
    let names = f[13].split(separator: ",").compactMap { Int($0) }
    if names.count == 12 {
        for i in 0..<12 {
            let mine = ZiweiConst.palaceNames.firstIndex(of: chart.palaceNames[i]) ?? -1
            check("宫名·第\(i)宫", mine, names[i])
            comparedFields += 1
        }
    } else {
        fieldErrors["宫名·长度", default: 0] += 1
    }

    // 身宫所在宫
    check("身宫宫位", chart.bodyPalaceIndex, Int(f[14])!)
    comparedFields += 1

    // 空宫标记
    let emptyFlags = Array(f[15])
    if emptyFlags.count == 12 {
        for i in 0..<12 {
            check("空宫·第\(i)宫", chart.isEmptyPalace[i] ? 1 : 0, emptyFlags[i] == "1" ? 1 : 0)
            comparedFields += 1
        }
    } else {
        fieldErrors["空宫·长度", default: 0] += 1
    }

    // 大限
    let dStart = f[16].split(separator: ",").compactMap { Int($0) }
    let dStem = f[17].split(separator: ",").compactMap { Int($0) }
    let dBranch = f[18].split(separator: ",").compactMap { Int($0) }
    if dStart.count == 12 && dStem.count == 12 && dBranch.count == 12 {
        for i in 0..<12 {
            check("大限起限·第\(i)宫", chart.decadalStart[i], dStart[i])
            check("大限宫干·第\(i)宫", chart.decadalStem[i], dStem[i])
            check("大限宫支·第\(i)宫", chart.decadalBranch[i], dBranch[i])
            comparedFields += 3
        }
    } else {
        fieldErrors["大限·长度", default: 0] += 1
    }

    // 辅星煞星
    let misc = f[19].split(separator: ",").compactMap { Int($0) }
    if misc.count == ZiweiConst.miscStars.count {
        for i in 0..<misc.count {
            check("辅煞·\(ZiweiConst.miscStars[i])", chart.miscStarPalace[i], misc[i])
            comparedFields += 1
        }
    } else {
        fieldErrors["辅煞·长度", default: 0] += 1
    }

    for i in 0..<14 where chart.starPalaces[i] >= 0 {
        starPalaceSeen[i].insert(chart.starPalaces[i])
    }

    if !lineErrors.isEmpty {
        mismatchCount += 1
        if examples.count < 8 {
            examples.append("  农历 \(f[0])-\(f[1])-\(f[2]) \(f[3])时 \(f[4] == "1" ? "女" : "男")\(f[5] == "1" ? " 闰月" : "")\n"
                + lineErrors.map { "      · " + $0 }.joined(separator: "\n"))
        }
    }
}

let elapsed = Date().timeIntervalSince(started)

print("")
print("════════════════════════════════════════════════════")
print("紫微排盘 · 全量对照（基准：iztro）")
print("════════════════════════════════════════════════════")
print(String(format: "对照命盘：%d 条 · 耗时 %.1f 秒", total, elapsed))
print(String(format: "逐字段比对：%d 项（每张命盘 %d 项）", comparedFields, comparedFields / max(total, 1)))
print(String(format: "完全一致：%d 条（%.4f%%）", total - mismatchCount, Double(total - mismatchCount) / Double(max(total, 1)) * 100))
print(String(format: "存在差异：%d 条", mismatchCount))
if malformedLines > 0 { print("格式异常行：\(malformedLines)") }
if !fieldErrors.isEmpty {
    print("\n按字段统计差异：")
    for (k, v) in fieldErrors.sorted(by: { $0.value > $1.value }) {
        print(String(format: "  %-18@ %d", k as NSString, v))
    }
    print("\n差异示例：")
    examples.forEach { print($0) }
} else {
    print("""

    逐条一致的字段：
      第一层  命宫 · 身宫 · 五行局 · 紫微宫 · 天府宫 · 十四主星宫位 · 四化（禄权科忌）
      第二层  十二宫名 · 身宫宫位 · 空宫标记 · 大限起限 · 大限宫干 · 大限宫支 · 十六颗辅煞星宫位
    """)
}

// 分布自检
print("\n覆盖自检：")
var uncovered: [String] = []
for i in 0..<14 where starPalaceSeen[i].count != 12 {
    uncovered.append("\(ZiweiConst.majorStars[i])(\(starPalaceSeen[i].count)宫)")
}
if uncovered.isEmpty {
    print("  十四主星各自都在 12 个宫位出现过，样本覆盖完整")
} else {
    print("  未全覆盖：" + uncovered.joined(separator: " "))
}

exit(mismatchCount == 0 ? 0 : 1)

// MARK: - 流年层对照

/// 逐条比对「大限宫 · 流年命宫 · 流年四化」。
///
/// 基准行格式（制表符分隔）：
///   农历年 月 日 时支序 性别 闰月 | 目标年 | 大限宫 | 流年命宫 | 流年四化
func runAnnualVerify(path: String) -> Int {
    guard let content = try? String(contentsOfFile: path, encoding: .utf8) else {
        FileHandle.standardError.write("读不到文件：\(path)\n".data(using: .utf8)!)
        return 2
    }

    var total = 0
    var mismatchCount = 0
    var malformedLines = 0
    var comparedFields = 0
    var fieldErrors: [String: Int] = [:]
    var examples: [String] = []
    var yearlyPalaceSeen = Set<Int>()
    var decadalCovered = Set<Int>()
    var outOfRangeDecadal = 0

    let started = Date()

    for rawLine in content.split(separator: "\n", omittingEmptySubsequences: true) {
        if rawLine.hasPrefix("#") { continue }
        let f = rawLine.split(separator: "\t", omittingEmptySubsequences: false)
        guard f.count >= 10 else { malformedLines += 1; continue }

        let input = ZiweiInput(
            lunarYear: Int(f[0])!,
            lunarMonth: Int(f[1])!,
            lunarDay: Int(f[2])!,
            hourBranch: Int(f[3])!,
            isFemale: f[4] == "1",
            isLeapMonth: f[5] == "1"
        )
        let targetYear = Int(f[6])!
        let chart = ZiweiEngine.chart(input)
        let annual = ZiweiEngine.annual(chart, birthLunarYear: input.lunarYear, year: targetYear)
        total += 1

        var lineErrors: [String] = []
        func check(_ name: String, _ mine: Int, _ theirs: Int) {
            comparedFields += 1
            if mine != theirs {
                fieldErrors[name, default: 0] += 1
                lineErrors.append("\(name): 本实现 \(mine) ≠ 基准 \(theirs)")
            }
        }

        check("大限宫", annual.decadalIndex, Int(f[7])!)
        check("流年命宫", annual.soulIndex, Int(f[8])!)

        let sihua = f[9].split(separator: ",").compactMap { Int($0) }
        if sihua.count == 4 {
            for k in 0..<4 {
                comparedFields += 1
                if annual.fourTransformations[k] != sihua[k] {
                    fieldErrors["流年四化·\(["禄", "权", "科", "忌"][k])", default: 0] += 1
                    lineErrors.append("流年四化\(["禄", "权", "科", "忌"][k]): 本实现 \(annual.fourTransformations[k]) ≠ 基准 \(sihua[k])")
                }
            }
        } else {
            fieldErrors["流年四化·长度", default: 0] += 1
        }

        yearlyPalaceSeen.insert(annual.soulIndex)
        if annual.decadalIndex >= 0 { decadalCovered.insert(annual.decadalIndex) } else { outOfRangeDecadal += 1 }

        if !lineErrors.isEmpty {
            mismatchCount += 1
            if examples.count < 8 {
                examples.append("  农历 \(f[0])-\(f[1])-\(f[2]) \(f[3])时 \(f[4] == "1" ? "女" : "男") → \(targetYear) 年（虚岁 \(annual.xuSui)）\n"
                    + lineErrors.map { "      · " + $0 }.joined(separator: "\n"))
            }
        }
    }

    let elapsed = Date().timeIntervalSince(started)

    print("")
    print("════════════════════════════════════════════════════")
    print("紫微流年层 · 全量对照（基准：iztro）")
    print("════════════════════════════════════════════════════")
    print(String(format: "对照流年：%d 组 · 耗时 %.1f 秒", total, elapsed))
    print(String(format: "逐字段比对：%d 项（每例 %d 项）", comparedFields, comparedFields / max(total, 1)))
    print(String(format: "完全一致：%d 组（%.4f%%）", total - mismatchCount, Double(total - mismatchCount) / Double(max(total, 1)) * 100))
    print(String(format: "存在差异：%d 组", mismatchCount))
    if malformedLines > 0 { print("格式异常行：\(malformedLines)") }
    if !fieldErrors.isEmpty {
        print("\n按字段统计差异：")
        for (k, v) in fieldErrors.sorted(by: { $0.value > $1.value }) {
            print(String(format: "  %-22@ %d", k as NSString, v))
        }
        print("\n差异示例：")
        examples.forEach { print($0) }
    } else {
        print("""

        逐条一致的字段：
          大限宫 · 流年命宫 · 流年四化（禄权科忌）
        """)
    }

    print("\n覆盖自检：")
    print("  流年命宫覆盖 \(yearlyPalaceSeen.count)/12 宫 · 大限宫覆盖 \(decadalCovered.count)/12 宫")
    if outOfRangeDecadal > 0 { print("  超出大限表范围：\(outOfRangeDecadal) 组（虚岁 116 以上）") }

    return mismatchCount == 0 ? 0 : 1
}
