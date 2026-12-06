import Foundation
import LifaCore

/*
 历法全量对照：Swift 实现 vs lunar-javascript 基准
 用法：lifa-verify <golden.tsv>

 基准行格式（制表符分隔）：
   公历年 月 日 时 | 农历年 月 日 闰 | 年柱 月柱 日柱 时柱 | 时辰支 旬空1 旬空2
*/

let args = CommandLine.arguments
guard args.count >= 2 else {
    FileHandle.standardError.write("用法: lifa-verify <golden.tsv>\n".data(using: .utf8)!)
    exit(2)
}
let path = args[1]
guard let content = try? String(contentsOfFile: path, encoding: .utf8) else {
    FileHandle.standardError.write("读不到文件：\(path)\n".data(using: .utf8)!)
    exit(2)
}

// 用固定东八区：Asia/Shanghai 在 1941、1945、1986–1991 夏天等时段返回 UTC+9，
// 那是历史上的夏令时与战时制，命理排盘要用标准时间。
let zone = Lifa.standardTime
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = zone

var total = 0
var mismatchCount = 0
var fieldErrors: [String: Int] = [:]
var examples: [String] = []
var comparedFields = 0
var malformed = 0
var yearHistogram: [Int: Int] = [:]

let started = Date()

for rawLine in content.split(separator: "\n", omittingEmptySubsequences: true) {
    if rawLine.hasPrefix("#") { continue }
    let f = rawLine.split(separator: "\t", omittingEmptySubsequences: false)
    guard f.count >= 15 else { malformed += 1; continue }
    guard let y = Int(f[0]), let m = Int(f[1]), let d = Int(f[2]), let h = Int(f[3]) else {
        malformed += 1; continue
    }

    var comps = DateComponents()
    comps.year = y; comps.month = m; comps.day = d; comps.hour = h; comps.minute = 30
    guard let date = calendar.date(from: comps),
          let moment = Lifa.moment(at: date, timeZone: zone) else {
        malformed += 1; continue
    }
    total += 1

    var errors: [String] = []
    func check(_ name: String, _ mine: Int, _ theirs: Int) {
        comparedFields += 1
        if mine != theirs {
            fieldErrors[name, default: 0] += 1
            errors.append("\(name): 本实现 \(mine) ≠ 基准 \(theirs)")
        }
    }

    // 农历
    check("农历年", moment.lunar.year, Int(f[4])!)
    check("农历月", moment.lunar.month, Int(f[5])!)
    check("农历日", moment.lunar.day, Int(f[6])!)
    check("闰月", moment.lunar.isLeapMonth ? 1 : 0, Int(f[7])!)

    // 四柱
    check("年柱", moment.pillars.year.cycleIndex, Int(f[8])!)
    check("月柱", moment.pillars.month.cycleIndex, Int(f[9])!)
    check("日柱", moment.pillars.day.cycleIndex, Int(f[10])!)
    check("时柱", moment.pillars.hour.cycleIndex, Int(f[11])!)

    // 时辰与旬空
    check("时辰支", moment.hourBranch, Int(f[12])!)
    check("旬空一", moment.xunKong.0, Int(f[13])!)
    check("旬空二", moment.xunKong.1, Int(f[14])!)

    if !errors.isEmpty {
        mismatchCount += 1
        yearHistogram[y, default: 0] += 1
        if examples.count < 40 {
            examples.append("  \(y)-\(m)-\(d) \(h):30\n" + errors.map { "      · " + $0 }.joined(separator: "\n"))
        }
    }
}

let elapsed = Date().timeIntervalSince(started)
let name = (path as NSString).lastPathComponent

print("")
print("════════════════════════════════════════════════════")
print("历法对照 · \(name)（基准：lunar-javascript）")
print("════════════════════════════════════════════════════")
print(String(format: "对照时刻：%d 个 · 耗时 %.1f 秒", total, elapsed))
print(String(format: "逐字段比对：%d 项（每个时刻 %d 项）", comparedFields, comparedFields / max(total, 1)))
print(String(format: "完全一致：%d 个（%.4f%%）", total - mismatchCount,
             Double(total - mismatchCount) / Double(max(total, 1)) * 100))
print(String(format: "存在差异：%d 个", mismatchCount))
if malformed > 0 { print("格式异常行：\(malformed)") }
if !yearHistogram.isEmpty {
    print("\n差异按年份分布：")
    for (y, c) in yearHistogram.sorted(by: { $0.value > $1.value }).prefix(20) {
        print("  \(y) 年：\(c) 天")
    }
}

if !fieldErrors.isEmpty {
    print("\n按字段统计差异：")
    for (k, v) in fieldErrors.sorted(by: { $0.value > $1.value }) {
        print(String(format: "  %-12@ %d", k as NSString, v))
    }
    print("\n差异示例：")
    examples.forEach { print($0) }
} else {
    print("\n逐条一致：农历年月日 · 闰月 · 年柱 · 月柱 · 日柱 · 时柱 · 时辰 · 旬空")
}

exit(mismatchCount == 0 ? 0 : 1)
