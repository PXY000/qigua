import Foundation
import SwiftUI
import LifaCore
import QiguaCore

/// 一次占问的存档。只存「输入」，结论一律由核心引擎重算 —— 同一个时刻永远同一结果。
struct ReadingRecord: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var instant: Date
    var question: String
    var categoryRaw: String
    var status: String = "wait"      // wait / yes / no
    /// 起课所用的规则集 —— 规则变了，旧卦例仍按当时的规则重算
    var rulesetRaw: String = XiaoliurenRuleset.nine.rawValue
    /// 起卦方式。旧存档里没有这一项，一律按时刻起课处理
    var methodRaw: String?
    /// 手摇六爻的爻值（6/7/8/9，初爻在前）；时刻起课为 nil
    var coinValues: [Int]?

    var category: QuestionCategory { QuestionCategory(rawValue: categoryRaw) ?? .general }
    var ruleset: XiaoliurenRuleset { XiaoliurenRuleset(rawValue: rulesetRaw) ?? .nine }
    var method: CastMethod { methodRaw.flatMap(CastMethod.init(rawValue:)) ?? .time }

    /// 重算这一课（确定性，不会变）
    func reading() -> QiguaReading? {
        guard let moment = Lifa.moment(at: instant, timeZone: Lifa.standardTime) else { return nil }
        if method == .coins, let values = coinValues, let yaogua = Yaogua(values: values) {
            return Qigua.reading(moment: moment, category: category, yaogua: yaogua, ruleset: ruleset)
        }
        return Qigua.reading(moment: moment, category: category, ruleset: ruleset)
    }

    func palace(_ index: Int) -> XiaoliurenPalace {
        Xiaoliuren.palaces(for: ruleset)[index]
    }
}

@Observable
final class AppState {
    var tab: Int = 0

    /// 起课页
    var question: String = ""
    var category: QuestionCategory = .general
    /// 起卦方式：时刻起课 / 手动摇卦
    var mode: CastMethod = .time
    var casting: Bool = false
    var current: QiguaReading?
    /// 每次落定后自增，用于触发界面滚动
    var readingVersion: Int = 0
    /// 被「一事不二占」拦下时的说明
    var blockMessage: String?
    /// 当前落定的宫位索引（动画用），-1 表示未起课
    var ringHighlight: Int = -1
    var ringPhase: String = "六宫掌诀"

    /// 手摇的六爻（初爻在前）
    var tosses: [YaoThrow] = []
    /// 铜钱正在摇
    var tossing: Bool = false
    /// 起卦之时：第一爻摇出时定格，之后不再变
    var castMoment: Date?

    var records: [ReadingRecord] = []

    /// 本命资料。只存本机、AES-GCM 加密放 UserDefaults，密钥在 Keychain。
    var birth: BirthProfile?

    /// 由生辰推出的命盘。没录生辰时为 nil，起课页/解读页据此决定是否带命盘。
    var natal: NatalChart? { birth.flatMap(NatalChart.init(profile:)) }

    /// 写入或清除生辰资料（同时落盘）
    func setBirth(_ profile: BirthProfile?) {
        birth = profile
        BirthVault.save(profile)
    }

    /// 大模型接入配置（Key 在 Keychain）
    var aiConfig: AIConfig = .load()

    /// Key 没能写进 Keychain 时的说明（未签名的构建会出现）
    var aiKeyWarning: String?

    func setAIConfig(_ config: AIConfig) {
        aiConfig = config
        let stored = config.save()
        aiKeyWarning = stored ? nil : "Key 没能存进这台手机的钥匙串，这次运行结束后要重填。正常签名安装的版本不会有这个问题。"
    }

    /// 同一张卦在两课之间的最短间隔（秒）
    static let minimumInterval: TimeInterval = 60
    private var lastCastAt: Date?

    /// 设置
    /// 起课规则集，默认九宫完整版
    var ruleset: XiaoliurenRuleset = .nine

    /// 改规则集要显式落盘 —— 不用 didSet，`@Observable` 宏展开后属性观察器行为不可靠
    func setRuleset(_ newValue: XiaoliurenRuleset) {
        ruleset = newValue
        UserDefaults.standard.set(newValue.rawValue, forKey: rulesetKey)
    }

    private let storeKey = "qigua.records.v1"
    private let rulesetKey = "qigua.ruleset.v1"
    private let modeKey = "qigua.mode.v1"

    /// 调试用：把「起课这一刻」钉死，便于复现同一课与截图核对（仅 DEBUG）
    private var debugCastInstant: Date?

    init() {
        loadRecords()
        birth = BirthVault.load()
        aiConfig = AIConfig.load()
        if let raw = UserDefaults.standard.string(forKey: rulesetKey),
           let saved = XiaoliurenRuleset(rawValue: raw) {
            ruleset = saved
        }
        if let raw = UserDefaults.standard.string(forKey: modeKey),
           let saved = CastMethod(rawValue: raw) {
            mode = saved
        }
        #if DEBUG
        // 调试用：-tab N 直接打开指定页签，便于自动化截图核对
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-tab"), i + 1 < args.count, let t = Int(args[i + 1]) {
            tab = t
        }
        // -date "YYYY-MM-DD" 或 "YYYY-MM-DD HH:mm"：钉住起课时刻，便于复现同一课
        if let i = args.firstIndex(of: "-date"), i + 1 < args.count {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = Lifa.standardTime
            f.dateFormat = "yyyy-MM-dd HH:mm"
            var parsed = f.date(from: args[i + 1])
            if parsed == nil {
                f.dateFormat = "yyyy-MM-dd"
                parsed = f.date(from: args[i + 1])
            }
            debugCastInstant = parsed
        }
        // -mode coins / -toss N：直接进入摇卦态，便于自动化截图核对
        if let i = args.firstIndex(of: "-mode"), i + 1 < args.count,
           let m = CastMethod(rawValue: args[i + 1]) {
            mode = m
        }
        if let i = args.firstIndex(of: "-toss"), i + 1 < args.count, let n = Int(args[i + 1]) {
            castMoment = debugCastInstant ?? Date()
            for _ in 0..<max(0, min(6, n)) { tosses.append(YaoThrow.random()) }
        }
        // -autotoss：摇满六爻并落卦，便于核对摇卦的解读排版
        if args.contains("-autotoss") {
            mode = .coins
            castMoment = debugCastInstant ?? Date()
            tosses.removeAll()
            for _ in 0..<6 { tosses.append(YaoThrow.random()) }
            settleCoins()
        }
        // -clearbirth / -seedbirth：清掉或塞一份示例生辰，便于截图与回归
        if args.contains("-clearbirth") {
            setBirth(nil)
        }
        if args.contains("-seedbirth"), birth == nil {
            setBirth(BirthProfile(year: 1990, month: 6, day: 15, hourBranch: 6, isFemale: false))
        }
        // -seedai：把解读来源指向本机假服务端，便于离线核对「事实包 → 模型 → 解读」整条链路
        if args.contains("-seedai") {
            var config = AIConfig(providerID: "custom",
                                  baseURL: "http://127.0.0.1:8765/v1",
                                  model: "mock-model",
                                  apiKey: "local-test-key")
            // -aimodel / -aikey：用来复现「模型名不对」「Key 无效」这几类报错
            if let i = args.firstIndex(of: "-aimodel"), i + 1 < args.count {
                config.model = args[i + 1]
            }
            if let i = args.firstIndex(of: "-aikey"), i + 1 < args.count {
                config.apiKey = args[i + 1]
            }
            setAIConfig(config)
        }
        #endif
    }

    // MARK: - 起课

    /// 距离下一次可以起课还剩几秒
    var cooldownRemaining: Int {
        guard let last = lastCastAt else { return 0 }
        return max(0, Int((Self.minimumInterval - Date().timeIntervalSince(last)).rounded(.up)))
    }

    /// 切换起卦方式
    func setMode(_ newValue: CastMethod) {
        mode = newValue
        blockMessage = nil
        UserDefaults.standard.set(newValue.rawValue, forKey: modeKey)
    }

    /// 当前规则集下第 index 宫
    func palace(_ index: Int) -> XiaoliurenPalace {
        Xiaoliuren.palaces(for: ruleset)[index]
    }

    /// 用户按下「起课」的那一刻（时刻起课）
    func cast() {
        let instant = debugCastInstant ?? Date()

        // 规则一：短时间内不重复起卦
        if cooldownRemaining > 0 {
            blockMessage = "刚刚才起过一课，请等 \(cooldownRemaining) 秒。一事不二占，反复重摇卦气反覆。"
            return
        }

        guard let moment = Lifa.moment(at: instant, timeZone: Lifa.standardTime) else { return }

        // 规则二：同一时辰、同一件事不重复起卦（同一时辰起出来的卦本来就一样）
        let asked = question.trimmingCharacters(in: .whitespacesAndNewlines)
        if !asked.isEmpty {
            let key = Self.shichenKey(moment)
            if let dup = records.first(where: {
                $0.question == asked && $0.reading().map { Self.shichenKey($0.moment) } == key
            }) {
                blockMessage = "「\(asked)」在这一时辰已经占过了。同一时辰卦象相同，不必再问。"
                current = dup.reading()
                readingVersion += 1
                return
            }
        }

        blockMessage = nil
        // 闸门按真实时间算，卦按 instant（调试时可钉住）算
        lastCastAt = Date()
        let reading = Qigua.reading(moment: moment, category: category, ruleset: ruleset)

        casting = true
        current = nil

        // 六宫动画：月 → 日 → 时
        let steps = buildSteps(reading)
        runSteps(steps, reading: reading)
    }

    // MARK: - 手动摇卦

    /// 能否再摇一爻
    var canToss: Bool { !tossing && !casting && tosses.count < 6 }

    /// 六爻已摇满
    var tossesComplete: Bool { tosses.count == 6 }

    /// 摇一爻。第一爻落下之时即定为「起卦之时」，之后四柱、六神、旬空都不再变。
    ///
    /// 注意这里的闸门不能用 `canToss`：界面摇卦时会先把 `tossing` 置真，
    /// 再用 `tossing` 去挡按钮，两个判断叠在一起就会谁也摇不出来。
    /// 互斥由界面（按钮 disabled）兜住，这里只挡「正在落卦」与「已满六爻」。
    @discardableResult
    func tossOne() -> YaoThrow? {
        guard !casting, tosses.count < 6 else { return nil }
        if tosses.isEmpty {
            if cooldownRemaining > 0 {
                blockMessage = "刚刚才起过一课，请等 \(cooldownRemaining) 秒。一事不二占，反复重摇卦气反覆。"
                return nil
            }
            blockMessage = nil
            castMoment = Date()
        }
        let throwOne = YaoThrow.random()
        tosses.append(throwOne)
        if tosses.count == 6 { settleCoins() }
        return throwOne
    }

    /// 撤销上一爻
    func undoToss() {
        guard !tossing, !casting, !tosses.isEmpty else { return }
        tosses.removeLast()
        if tosses.isEmpty { castMoment = nil }
        blockMessage = nil
    }

    /// 重新摇（清空六爻）
    func resetToss() {
        guard !tossing, !casting else { return }
        tosses.removeAll()
        castMoment = nil
        blockMessage = nil
    }

    /// 六爻摇满，落定成卦
    private func settleCoins() {
        let values = tosses.map(\.value)
        guard let when = castMoment,
              let yaogua = Yaogua(values: values),
              let moment = Lifa.moment(at: when, timeZone: Lifa.standardTime) else { return }

        blockMessage = nil
        lastCastAt = Date()
        let reading = Qigua.reading(moment: moment, category: category, yaogua: yaogua, ruleset: ruleset)

        casting = true
        current = nil
        // 卦由手摇定，势仍按起卦之时数宫：月 → 日 → 时
        runSteps(buildSteps(reading), reading: reading, method: .coins, coinValues: values)
    }

    /// 下一爻的位次名（初、二、三、四、五、上）
    var nextYaoName: String {
        ["初", "二", "三", "四", "五", "上"][min(tosses.count, 5)]
    }

    /// 同一「时辰」的判定键：农历日 + 时辰地支
    static func shichenKey(_ m: LifaMoment) -> String {
        "\(m.lunar.year)-\(m.lunar.month)-\(m.lunar.day)-\(m.lunar.isLeapMonth)-\(m.hourBranch)"
    }

    private func buildSteps(_ r: QiguaReading) -> [(Int, String)] {
        let n = Xiaoliuren.palaces(for: ruleset).count
        var seq: [(Int, String)] = []
        var p = 0
        seq.append((0, "数月至"))
        for _ in 1..<max(1, r.moment.lunar.month) { p = (p + 1) % n; seq.append((p, "数月至")) }
        for _ in 1..<max(1, r.moment.lunar.day) { p = (p + 1) % n; seq.append((p, "数日至")) }
        for _ in 0..<r.moment.hourBranch { p = (p + 1) % n; seq.append((p, "数时至")) }
        return seq
    }

    private func runSteps(_ steps: [(Int, String)], reading: QiguaReading,
                          method: CastMethod = .time, coinValues: [Int]? = nil) {
        let per = max(0.05, min(0.13, 2.2 / Double(steps.count)))
        var index = 0
        func tick() {
            guard index < steps.count else {
                finish(reading, method: method, coinValues: coinValues)
                return
            }
            let (palace, phase) = steps[index]
            ringHighlight = palace
            ringPhase = phase + Xiaoliuren.palaces(for: ruleset)[palace].name
            index += 1
            let progress = Double(index) / Double(steps.count)
            let delay = per * (0.6 + 0.5 * (1 - progress))
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { tick() }
        }
        tick()
    }

    private func finish(_ reading: QiguaReading,
                        method: CastMethod = .time, coinValues: [Int]? = nil) {
        current = reading
        readingVersion += 1
        ringHighlight = reading.xiaoliuren.hourIndex
        ringPhase = "时宫落定"
        casting = false

        let record = ReadingRecord(
            instant: reading.moment.instant,
            question: question.isEmpty ? "未写所问，按\(reading.category.name)断" : question,
            categoryRaw: reading.category.rawValue,
            rulesetRaw: ruleset.rawValue,
            methodRaw: method.rawValue,
            coinValues: coinValues
        )
        records.insert(record, at: 0)
        saveRecords()
    }

    // MARK: - 卦例

    func setStatus(_ status: String, for id: UUID) {
        guard let i = records.firstIndex(where: { $0.id == id }) else { return }
        records[i].status = status
        saveRecords()
    }

    func deleteRecord(_ id: UUID) {
        records.removeAll { $0.id == id }
        saveRecords()
    }

    var verifiedCount: Int { records.filter { $0.status == "yes" || $0.status == "no" }.count }
    var hitCount: Int { records.filter { $0.status == "yes" }.count }
    var hitRate: Int {
        verifiedCount == 0 ? 0 : Int((Double(hitCount) / Double(verifiedCount) * 100).rounded())
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: storeKey)
        }
    }

    private func loadRecords() {
        guard let data = UserDefaults.standard.data(forKey: storeKey),
              let list = try? JSONDecoder().decode([ReadingRecord].self, from: data) else { return }
        records = list
    }
}
