import Foundation
import CryptoKit
import Security
import LifaCore
import ZiweiCore

/// 生辰资料。
///
/// 两条硬规矩：
/// 1. **只存本机**，用 AES-GCM 加密后写进 UserDefaults，密钥放 Keychain（本机专属、不随备份迁移）。
/// 2. **绝不进事实包**。接大模型时，发出去的只有本机算好的结论文字，
///    原始生日、时辰、性别一律不出手机 —— 见 `QiguaFactPack`。
struct BirthProfile: Codable, Equatable {
    enum CalendarKind: String, Codable, CaseIterable {
        case solar, lunar

        var title: String { self == .solar ? "公历" : "农历" }
    }

    var calendar: CalendarKind = .solar
    var year: Int
    var month: Int
    var day: Int
    /// 时辰地支索引：0=子 … 11=亥
    var hourBranch: Int
    var isFemale: Bool
    /// 只有农历输入且该年该月真有闰月时才为真
    var isLeapMonth: Bool = false
    var savedAt: Date = Date()

    /// 农历表覆盖范围
    static let yearRange = LunarTable.firstYear...LunarTable.lastYear

    /// 输入的日期是否落在农历表覆盖范围内、且是真实存在的日期
    var isValid: Bool {
        guard Self.yearRange.contains(year), (1...12).contains(month), (1...30).contains(day),
              (0..<12).contains(hourBranch) else { return false }
        switch calendar {
        case .solar:
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = Lifa.standardTime
            var c = DateComponents()
            c.year = year; c.month = month; c.day = day
            guard let d = cal.date(from: c) else { return false }
            let back = cal.dateComponents([.year, .month, .day], from: d)
            return back.year == year && back.month == month && back.day == day
        case .lunar:
            if isLeapMonth {
                guard LunarTable.leapMonth(year) == month else { return false }
                return day <= LunarTable.leapDays(year)
            }
            return day <= LunarTable.monthDays(year, month)
        }
    }

    /// 换算出的农历生日
    var lunar: LunarDate? {
        guard isValid else { return nil }
        switch calendar {
        case .solar:
            return LunarCalendar.solarToLunar(year: year, month: month, day: day)
        case .lunar:
            return LunarDate(year: year, month: month, day: day, isLeapMonth: isLeapMonth)
        }
    }

    /// 换算出的公历生日（用于显示）
    var solar: (year: Int, month: Int, day: Int)? {
        switch calendar {
        case .solar:
            return (year, month, day)
        case .lunar:
            return LunarCalendar.lunarToSolar(
                LunarDate(year: year, month: month, day: day, isLeapMonth: isLeapMonth))
        }
    }

    var hourBranchName: String { GanZhi.branches[hourBranch] + "时" }

    var ziweiInput: ZiweiInput? {
        guard let lunar else { return nil }
        return ZiweiInput(lunarYear: lunar.year, lunarMonth: lunar.month, lunarDay: lunar.day,
                          hourBranch: hourBranch, isFemale: isFemale, isLeapMonth: lunar.isLeapMonth)
    }

    /// 该年此月是否真的有闰月，供输入界面判断
    var isLeapMonthAvailable: Bool {
        guard calendar == .lunar, Self.yearRange.contains(year) else { return false }
        return LunarTable.leapMonth(year) == month
    }
}

// MARK: - 本机加密存放

/// 生辰的加密存放处。
///
/// 数据加密后写进 UserDefaults；密钥放在 Keychain 的
/// `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` 条目里 —— 只存在本机、不进 iCloud 备份迁移。
/// 换手机拿到的密文没有密钥，等同废纸。
enum BirthVault {
    private static let service = "com.ashy.qigua"
    private static let account = "birth-vault-key"
    private static let storageKey = "qigua.birth.v1"

    private static func loadKey() -> SymmetricKey? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data, data.count == 32 else { return nil }
        return SymmetricKey(data: data)
    }

    private static func makeKey() -> SymmetricKey? {
        let key = SymmetricKey(size: .bits256)
        let data = key.withUnsafeBytes { Data($0) }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData as String: data
        ]
        SecItemDelete(query as CFDictionary)
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess ? key : nil
    }

    private static func key(createIfNeeded: Bool) -> SymmetricKey? {
        if let existing = loadKey() { return existing }
        return createIfNeeded ? makeKey() : nil
    }

    /// 是否有条件加密保存（Keychain 可用）
    static var isAvailable: Bool { key(createIfNeeded: false) != nil || makeKey() != nil }

    static func save(_ profile: BirthProfile?) {
        guard let profile else {
            UserDefaults.standard.removeObject(forKey: storageKey)
            return
        }
        guard let key = key(createIfNeeded: true),
              let plain = try? JSONEncoder().encode(profile),
              let sealed = try? AES.GCM.seal(plain, using: key),
              let blob = sealed.combined else { return }
        UserDefaults.standard.set(blob, forKey: storageKey)
    }

    static func load() -> BirthProfile? {
        guard let blob = UserDefaults.standard.data(forKey: storageKey),
              let key = key(createIfNeeded: false),
              let box = try? AES.GCM.SealedBox(combined: blob),
              let plain = try? AES.GCM.open(box, using: key),
              let profile = try? JSONDecoder().decode(BirthProfile.self, from: plain) else { return nil }
        return profile
    }

    static func clear() { UserDefaults.standard.removeObject(forKey: storageKey) }
}

// MARK: - 由生辰推出的命盘与岁运

/// 生辰 + 某个时点 → 本命盘与流年层。
///
/// App 里所有「结合命盘说话」的地方都从这里取数，保证同一份生辰每次推出来的东西一致。
struct NatalChart {
    let profile: BirthProfile
    let chart: ZiweiChart
    let birthLunar: LunarDate

    init?(profile: BirthProfile) {
        guard let input = profile.ziweiInput, let lunar = profile.lunar else { return nil }
        self.profile = profile
        self.chart = ZiweiEngine.chart(input)
        self.birthLunar = lunar
    }

    /// 某时点的流年层（虚岁、大限宫、流年命宫、流年四化）
    func annual(at instant: Date) -> ZiweiAnnual? {
        guard let moment = Lifa.moment(at: instant, timeZone: Lifa.standardTime) else { return nil }
        return ZiweiEngine.annual(chart, birthLunarYear: birthLunar.year, year: moment.lunar.year)
    }

    var fiveElementsName: String {
        switch chart.fiveElements {
        case 2: return "水二局"
        case 3: return "木三局"
        case 4: return "金四局"
        case 5: return "土五局"
        default: return "火六局"
        }
    }

    /// 五行局对应的五行（水二→水）
    var bureauWuXing: String {
        String(fiveElementsName.prefix(1))
    }

    var soulStars: [String] {
        var stars = chart.majorStars(at: chart.soulIndex)
        if stars.isEmpty {
            let borrowed = chart.borrowedFrom[chart.soulIndex]
            if borrowed >= 0 { stars = chart.majorStars(at: borrowed) }
        }
        return stars
    }

    /// 某宫的主星；空宫借对宫
    func stars(at palaceIndex: Int) -> (stars: [String], borrowed: Bool) {
        let own = chart.majorStars(at: palaceIndex)
        if !own.isEmpty { return (own, false) }
        let borrowed = chart.borrowedFrom[palaceIndex]
        return (borrowed >= 0 ? chart.majorStars(at: borrowed) : [], true)
    }

    /// 该宫主星所带的生年四化（禄权科忌）
    func transformations(at palaceIndex: Int) -> [(star: String, kind: String)] {
        let kinds = ["禄", "权", "科", "忌"]
        let stars = chart.majorStars(at: palaceIndex)
        var out: [(String, String)] = []
        for (k, starIndex) in chart.fourTransformations.enumerated() {
            let name = ZiweiConst.allStars[starIndex]
            if stars.contains(name) { out.append((name, kinds[k])) }
        }
        return out
    }
}
