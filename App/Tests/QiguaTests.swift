import XCTest
import Security
import LifaCore
import QiguaCore
import ZiweiCore
@testable import 起卦

/// 两条底线，用测试钉住：
/// 1. 事实包里绝不能出现生辰（年份、日期、时辰、农历生日都不行）；
/// 2. 命盘文案不能把宫名拼重（「命宫宫」「命宫命宫」这种）。
final class FactPackPrivacyTests: XCTestCase {

    private let sampleBirth = BirthProfile(year: 1990, month: 6, day: 15,
                                           hourBranch: 6, isFemale: false)

    private func moment(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int = 30) -> LifaMoment {
        var comps = DateComponents()
        comps.year = y; comps.month = mo; comps.day = d; comps.hour = h; comps.minute = mi
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        let date = cal.date(from: comps)!
        return Lifa.moment(at: date, timeZone: Lifa.standardTime)!
    }

    private func pack(category: QuestionCategory, question: String = "") -> String {
        let reading = Qigua.reading(moment: moment(2026, 10, 4, 14), category: category)
        let natal = NatalChart(profile: sampleBirth)
        let insight = natal.flatMap { ZiweiInsight.make(reading: reading, natal: $0) }
        let anchor = TimingAnchor.make(reading: reading, natal: natal)
        return QiguaFactPack.text(reading: reading, question: question,
                                  natal: natal, insight: insight, anchor: anchor)
    }

    /// 事实包里不能有任何能反推出生辰的字段
    func testFactPackCarriesNoBirthData() {
        let text = pack(category: .general, question: "这份工作还要不要等")

        for leak in ["1990", "6月15", "06-15", "午时", "五月廿三", "廿三",
                     "乾造", "坤造", "1990年", "生辰", "生日", "出生"] {
            // 「不含出生年月日时」这句是声明本身，允许出现
            let occurrences = text.components(separatedBy: leak).count - 1
            if leak == "出生" {
                XCTAssertEqual(text.components(separatedBy: "不含出生年月日时").count - 1,
                               occurrences, "「出生」只应出现在隐私声明里")
            } else {
                XCTAssertEqual(occurrences, 0, "事实包泄露了「\(leak)」")
            }
        }
    }

    /// 有命盘时，命盘段只给结论
    func testFactPackIncludesChartConclusionsWhenNatalIsKnown() {
        let text = pack(category: .wealth)
        XCTAssertTrue(text.contains("【命盘 · 紫微三合派】"))
        XCTAssertTrue(text.contains("五行局：火六局"))
        XCTAssertTrue(text.contains("命宫"))
        // 卦与命盘必须是「对上的三条 + 一句合成口径」，不是各写各的
        XCTAssertTrue(text.contains("【命卦相参】"), "事实包没有把卦和命盘对上")
        for label in ["落位：", "五行：", "四化：", "合起来："] {
            XCTAssertTrue(text.contains(label), "命卦相参缺「\(label)」这一行")
            XCTAssertFalse(text.contains("\(label)\n"), "命卦相参的「\(label)」是空的")
        }
        XCTAssertTrue(text.contains("【应期锚】"), "事实包没有带应期锚")
        XCTAssertFalse(text.contains("应期："), "应期出现了两套口径（旧的粗口径没有撤下）")
    }

    /// 没有命盘时，事实包不能凭空编一段命盘出来
    func testFactPackOmitsChartSectionWithoutNatal() {
        let reading = Qigua.reading(moment: moment(2026, 10, 4, 14), category: .general)
        let text = QiguaFactPack.text(reading: reading, question: "", natal: nil, insight: nil,
                                      anchor: TimingAnchor.make(reading: reading, natal: nil))
        XCTAssertFalse(text.contains("【命盘"))
        XCTAssertTrue(text.contains("【三法合断】"))
    }

    /// 宫名拼接不能出现「宫宫」
    func testInsightCopyNeverDoublesPalaceWord() {
        let natal = NatalChart(profile: sampleBirth)!
        for category in [QuestionCategory.general, .wealth, .career, .love,
                         .health, .travel, .study, .lost] {
            for hour in [0, 6, 11, 23] {
                let reading = Qigua.reading(moment: moment(2026, 10, 4, hour), category: category)
                guard let insight = ZiweiInsight.make(reading: reading, natal: natal) else {
                    return XCTFail("命盘相参没有生成")
                }
                let all = insight.narrative + insight.headline
                    + insight.rows.map(\.value).joined(separator: "|")
                XCTAssertFalse(all.contains("宫宫"), "宫名拼接重复：\(all)")
                XCTAssertFalse(all.contains("宫宫宫"), "宫名拼接重复：\(all)")
                XCTAssertFalse(insight.headline.isEmpty)
                XCTAssertFalse(insight.rows.isEmpty)
            }
        }
    }

    func testPalaceLabel() {
        XCTAssertEqual(ZiweiConst.palaceLabel("命宫"), "命宫")
        XCTAssertEqual(ZiweiConst.palaceLabel("财帛"), "财帛宫")
        XCTAssertEqual(ZiweiConst.palaceLabel("迁移"), "迁移宫")
    }
}

/// 应期锚：取支规则、远近三层、与命盘对照。这里把每一条都钉住，防止口径漂移。
final class TimingAnchorTests: XCTestCase {

    private let sampleBirth = BirthProfile(year: 1990, month: 6, day: 15,
                                           hourBranch: 6, isFemale: false)

    private func moment(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int = 30) -> LifaMoment {
        var comps = DateComponents()
        comps.year = y; comps.month = mo; comps.day = d; comps.hour = h; comps.minute = mi
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Lifa.standardTime
        let date = cal.date(from: comps)!
        return Lifa.moment(at: date, timeZone: Lifa.standardTime)!
    }

    /// 取支只按「空 → 动 → 静」三取一，且与用神状态一一对应
    func testPicksBranchByYongShenState() {
        let natal = NatalChart(profile: sampleBirth)
        let categories: [QuestionCategory] = [.general, .wealth, .career, .love,
                                              .health, .travel, .study, .lost]
        for hour in [0, 5, 11, 17, 23] {
            for category in categories {
                let reading = Qigua.reading(moment: moment(2026, 10, 4, hour), category: category)
                let anchor = TimingAnchor.make(reading: reading, natal: natal)
                let y = reading.yongShen

                if y.isKong {
                    XCTAssertEqual(anchor.branchName, y.branchName, "逢空应取填实之支")
                } else if y.isMoving, let changed = y.changedBranch {
                    XCTAssertEqual(anchor.branchName, GanZhi.branches[changed], "发动应取变爻之支")
                } else if !y.isMoving {
                    XCTAssertEqual(anchor.branchName, GanZhi.branches[(y.branch + 6) % 12],
                                   "安静应取冲用神之支")
                }

                for label in ["取支", "应日", "应月", "应年"] {
                    XCTAssertTrue(anchor.rows.contains { $0.label == label }, "应期锚缺 \(label) 行")
                }
                XCTAssertFalse(anchor.headline.isEmpty)
                XCTAssertFalse(anchor.narrative.isEmpty)
            }
        }
    }

    /// 远近三层取的是同一个地支：日支、月建、年支同名
    func testThreeLayersShareOneBranch() {
        for hour in [0, 8, 14, 21] {
            let reading = Qigua.reading(moment: moment(2026, 10, 4, hour), category: .wealth)
            let anchor = TimingAnchor.make(reading: reading, natal: nil)
            XCTAssertTrue(anchor.dayNote.contains("\(anchor.branchName)日") || anchor.dayNote.contains("不急"),
                          "应日没有落在同一地支上：\(anchor.dayNote)")
            XCTAssertTrue(anchor.monthNote.contains("\(anchor.branchName)月建"),
                          "应月没有落在同一地支上：\(anchor.monthNote)")
            XCTAssertTrue(anchor.yearNote.contains("\(anchor.branchName)年"),
                          "应年没有落在同一地支上：\(anchor.yearNote)")
        }
    }

    /// 有生辰时对到大限与流年；没有生辰时只给日/月/年并提示录生辰
    func testMapsToChartOnlyWhenNatalIsKnown() {
        let natal = NatalChart(profile: sampleBirth)
        let reading = Qigua.reading(moment: moment(2026, 10, 4, 14), category: .career)

        let withNatal = TimingAnchor.make(reading: reading, natal: natal)
        XCTAssertTrue(withNatal.rows.contains { $0.label == "大限" })
        XCTAssertTrue(withNatal.rows.contains { $0.label == "流年" })

        let without = TimingAnchor.make(reading: reading, natal: nil)
        XCTAssertFalse(without.rows.contains { $0.label == "大限" })
        XCTAssertTrue(without.rows.contains { $0.value.contains("录一次生辰") },
                      "没生辰却没有提示录生辰")
    }

    /// 「当令即应」：所求之支正是当月月建时，应月落在眼前这一月，不推到下一年
    func testMonthStaysInSeasonWhenBranchIsCurrent() {
        var hit = false
        for month in 1...12 {
            for day in [4, 12, 20, 28] {
                for hour in [1, 9, 15, 21] {
                    let reading = Qigua.reading(moment: moment(2026, month, day, hour),
                                                category: .general)
                    let anchor = TimingAnchor.make(reading: reading, natal: nil)
                    guard anchor.monthNote.contains("正在") else { continue }
                    hit = true
                    XCTAssertTrue(anchor.monthNote.contains("\(anchor.branchName)月建"),
                                  "当令月建与应期支不一致：\(anchor.monthNote)")
                    XCTAssertFalse(anchor.monthNote.contains("距今"),
                                   "当令的月不该再算「距今多少天」：\(anchor.monthNote)")
                }
            }
        }
        XCTAssertTrue(hit, "一整年都没有出现「当令即应」，应月可能一直在往后推")
    }
}

/// 接上自己的 API Key 之后，出错时要告诉用户「该改哪里」，而不是甩一句服务商的英文原文
final class AIErrorGuideTests: XCTestCase {

    private func classify(_ code: Int, _ message: String = "",
                          model: String = "deepseek-chat") -> AIError {
        AIInterpreter.classify(code: code, message: message, model: model)
    }

    func testMapsStatusToActionableReason() {
        XCTAssertEqual(classify(401), .unauthorized)
        XCTAssertEqual(classify(403), .unauthorized)
        XCTAssertEqual(classify(402), .insufficientBalance)
        XCTAssertEqual(classify(404), .modelUnavailable("deepseek-chat"))
        XCTAssertEqual(classify(500), .serverError(500))
        XCTAssertEqual(classify(503), .serverError(503))
    }

    /// 429 有两种意思：欠费了，还是点太快了
    func testSeparatesQuotaFromRateLimit() {
        XCTAssertEqual(classify(429, "You exceeded your current quota"), .insufficientBalance)
        XCTAssertEqual(classify(429, "余额不足"), .insufficientBalance)
        XCTAssertEqual(classify(429, "Rate limit reached for requests"), .rateLimited)
    }

    func testPointsAtModelNameWhenThatIsTheProblem() {
        XCTAssertEqual(classify(400, "The model `gpt-4o` does not exist"),
                       .modelUnavailable("deepseek-chat"))
        XCTAssertEqual(classify(400, "invalid request: temperature"),
                       .http(400, "invalid request: temperature"))
    }

    /// 报错文案里不许出现 Key 本身，也得是一句给人看的话
    func testMessageIsActionableAndLeaksNoKey() {
        let secret = "sk-abcdef1234567890"
        for code in [401, 402, 404, 429, 500] {
            let text = classify(code, "error for \(secret)").errorDescription ?? ""
            XCTAssertFalse(text.contains(secret), "\(code) 的报错里带出了 Key：\(text)")
            XCTAssertTrue(text.contains("。"), "\(code) 的提示不像一句给人看的话：\(text)")
        }
    }
}

/// 生成过的解读存本机：重看不重新花 token，但缓存有上限、指纹跟着事实包走
final class AIReadingStoreTests: XCTestCase {

    private let suite = "qigua.tests.ai.readings"
    private var defaults: UserDefaults!
    private var store: AIReadingStore!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suite)
        defaults.removePersistentDomain(forName: suite)
        store = AIReadingStore(defaults: defaults, storageKey: "test.readings", limit: 3)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testFingerprintFollowsFactPack() {
        let one = AIReadingStore.fingerprint(factPack: "【势】大安\n【变】艮为山")
        let same = AIReadingStore.fingerprint(factPack: "【势】大安\n【变】艮为山")
        let other = AIReadingStore.fingerprint(factPack: "【势】留连\n【变】艮为山")
        XCTAssertEqual(one, same)
        XCTAssertNotEqual(one, other, "换了卦却共用一份解读")
    }

    func testKeepsTextAndItsAuthor() {
        let key = AIReadingStore.fingerprint(factPack: "pack")
        store.store(.init(text: "写好的解读", label: "DeepSeek · deepseek-chat", savedAt: Date()),
                    for: key)
        XCTAssertEqual(store.entry(for: key)?.text, "写好的解读")
        XCTAssertEqual(store.entry(for: key)?.label, "DeepSeek · deepseek-chat")
    }

    func testTrimsOldestBeyondLimit() {
        for i in 0..<5 {
            store.store(.init(text: "第\(i)", label: "m",
                              savedAt: Date(timeIntervalSince1970: Double(i))),
                        for: "k\(i)")
        }
        XCTAssertEqual(store.entry(for: "k4")?.text, "第4")
        XCTAssertEqual(store.entry(for: "k3")?.text, "第3")
        XCTAssertNil(store.entry(for: "k0"), "最旧的一份没有清掉，缓存会一直涨")
    }
}

/// Key 按服务商分槽存：A 家的 Key 不会被当成 B 家的用
final class AIKeyScopeTests: XCTestCase {

    func testEachProviderHasItsOwnSlot() {
        XCTAssertEqual(AIKeychain.account(for: "openai"), "llm-api-key.openai")
        XCTAssertEqual(AIKeychain.account(for: "deepseek"), "llm-api-key.deepseek")
        XCTAssertEqual(AIKeychain.account(for: ""), "llm-api-key.custom")
        XCTAssertNotEqual(AIKeychain.account(for: "openai"), AIKeychain.account(for: "deepseek"))
    }

    func testKeyDoesNotLeakAcrossProviders() throws {
        // 先把旧版本遗留的单一槽位搬走，免得它被当成「哪家都有的 Key」
        _ = AIKeychain.load(providerID: "custom")

        let wrote = AIKeychain.save("key-for-a", providerID: "test-provider-a")
        print("=== keychain save status: \(wrote) ===")
        guard wrote == errSecSuccess else {
            throw XCTSkip("这个构建拿不到 Keychain（status \(wrote)），跳过")
        }
        XCTAssertEqual(AIKeychain.load(providerID: "test-provider-a"), "key-for-a")
        XCTAssertNil(AIKeychain.load(providerID: "test-provider-b"),
                     "B 家读到了 A 家的 Key")

        _ = AIKeychain.save("", providerID: "test-provider-a")
        XCTAssertNil(AIKeychain.load(providerID: "test-provider-a"), "清 Key 之后还读得到")
    }
}
