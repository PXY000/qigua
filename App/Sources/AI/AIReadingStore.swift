import Foundation
import CryptoKit

/// 已经生成过的解读，按事实包的指纹存在本机。
///
/// 同一课重看直接读回来，不再花一次 token；补了生辰、改了起课规则或换了问法，
/// 事实包变了、指纹跟着变，自然重新生成。文案是谁写的也一起记下，
/// 回头换了模型，旧解读仍然标着当时那个模型。
struct AIReadingStore {

    struct Entry: Codable, Equatable {
        var text: String
        /// 「服务商 · 模型」，换模型后旧文案仍然标得住出处
        var label: String
        var savedAt: Date
    }

    static let shared = AIReadingStore()

    private let defaults: UserDefaults
    private let storageKey: String
    private let limit: Int

    init(defaults: UserDefaults = .standard,
         storageKey: String = "qigua.ai.readings.v1",
         limit: Int = 60) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.limit = limit
    }

    /// 只认事实包：同一个卦、同一段命盘结论，换个模型也只是换个说法
    static func fingerprint(factPack: String) -> String {
        var hasher = SHA256()
        hasher.update(data: Data("qigua.reading.v1\u{1F}".utf8))
        hasher.update(data: Data(factPack.utf8))
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    func entry(for fingerprint: String) -> Entry? {
        all()[fingerprint]
    }

    func store(_ entry: Entry, for fingerprint: String) {
        var entries = all()
        entries[fingerprint] = entry
        if entries.count > limit {
            let overflow = entries.count - limit
            let oldest = entries.sorted { $0.value.savedAt < $1.value.savedAt }
                .prefix(overflow)
                .map(\.key)
            for key in oldest { entries.removeValue(forKey: key) }
        }
        write(entries)
    }

    func removeAll() {
        write([:])
    }

    private func all() -> [String: Entry] {
        guard let data = defaults.data(forKey: storageKey),
              let entries = try? JSONDecoder().decode([String: Entry].self, from: data) else { return [:] }
        return entries
    }

    private func write(_ entries: [String: Entry]) {
        guard !entries.isEmpty else {
            defaults.removeObject(forKey: storageKey)
            return
        }
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
