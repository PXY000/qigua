import Foundation
import Security

/// 大模型服务商预设。都走 OpenAI 兼容的 `/chat/completions`，
/// 所以换服务商只要改地址、模型名和 Key 三样。
struct AIProvider: Identifiable, Equatable {
    let id: String
    let name: String
    let baseURL: String
    let model: String
    let note: String

    static let all: [AIProvider] = [
        AIProvider(id: "openai", name: "OpenAI",
                   baseURL: "https://api.openai.com/v1", model: "gpt-4o-mini",
                   note: "platform.openai.com 申领"),
        AIProvider(id: "deepseek", name: "DeepSeek",
                   baseURL: "https://api.deepseek.com/v1", model: "deepseek-chat",
                   note: "platform.deepseek.com 申领"),
        AIProvider(id: "dashscope", name: "通义千问",
                   baseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1", model: "qwen-plus",
                   note: "阿里云百炼申领"),
        AIProvider(id: "moonshot", name: "Kimi",
                   baseURL: "https://api.moonshot.cn/v1", model: "moonshot-v1-8k",
                   note: "platform.moonshot.cn 申领"),
        AIProvider(id: "zhipu", name: "智谱 GLM",
                   baseURL: "https://open.bigmodel.cn/api/paas/v4", model: "glm-4-plus",
                   note: "open.bigmodel.cn 申领"),
        AIProvider(id: "siliconflow", name: "硅基流动",
                   baseURL: "https://api.siliconflow.cn/v1", model: "deepseek-ai/DeepSeek-V3",
                   note: "cloud.siliconflow.cn 申领"),
        AIProvider(id: "custom", name: "自定义",
                   baseURL: "", model: "", note: "填任意 OpenAI 兼容接口")
    ]

    static func named(_ id: String) -> AIProvider? {
        all.first { $0.id == id }
    }
}

/// 大模型接入配置。
///
/// Key 只进 Keychain（`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`，本机专属、不随备份迁移），
/// 其余三项（服务商 / 地址 / 模型）放 UserDefaults。
struct AIConfig: Equatable {
    var providerID: String = "openai"
    var baseURL: String = AIProvider.all[0].baseURL
    var model: String = AIProvider.all[0].model
    /// 从 Keychain 读出后驻留内存；不落 UserDefaults
    var apiKey: String = ""

    var providerName: String { AIProvider.named(providerID)?.name ?? "自定义" }

    var ready: Bool {
        !baseURL.trimmingCharacters(in: .whitespaces).isEmpty
            && !model.trimmingCharacters(in: .whitespaces).isEmpty
            && !apiKey.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// 补全成完整接口地址
    var endpoint: URL? {
        var text = baseURL.trimmingCharacters(in: .whitespaces)
        while text.hasSuffix("/") { text.removeLast() }
        guard !text.isEmpty else { return nil }
        if !text.hasSuffix("/chat/completions") { text += "/chat/completions" }
        guard let url = URL(string: text),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host?.isEmpty == false else { return nil }
        return url
    }

    // MARK: 落盘

    private static let configKey = "qigua.ai.config.v1"

    private struct Stored: Codable {
        var providerID: String
        var baseURL: String
        var model: String
    }

    static func load() -> AIConfig {
        var config = AIConfig()
        if let data = UserDefaults.standard.data(forKey: configKey),
           let stored = try? JSONDecoder().decode(Stored.self, from: data) {
            config.providerID = stored.providerID
            config.baseURL = stored.baseURL
            config.model = stored.model
        }
        config.apiKey = AIKeychain.load(providerID: config.providerID) ?? ""
        return config
    }

    /// 落盘。返回 Key 是否真的写进去了 —— 没签名的构建拿不到 Keychain，
    /// 那种情况下 Key 只在本次运行里有效，得让用户知道。
    @discardableResult
    func save() -> Bool {
        let stored = Stored(providerID: providerID, baseURL: baseURL, model: model)
        if let data = try? JSONEncoder().encode(stored) {
            UserDefaults.standard.set(data, forKey: Self.configKey)
        }
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            AIKeychain.save("", providerID: providerID)   // 清空总是允许的
            return true
        }
        let status = AIKeychain.save(key, providerID: providerID)
        return status == errSecSuccess && AIKeychain.load(providerID: providerID) == key
    }
}

/// API Key 的 Keychain 存放处
///
/// 每个服务商一个槽位：换服务商只影响自己那一个 Key，不会把 A 家的 Key 发给 B 家，
/// 来回切换也不用重填。所有 Key 都是本机专属（`ThisDeviceOnly`），不同步、不随备份迁移。
enum AIKeychain {
    private static let service = "com.ashy.qigua"
    /// 旧版本只有这一个不分服务商的槽位，读到就搬到当前服务商名下
    private static let legacyAccount = "llm-api-key"

    /// 每个服务商各自的 Keychain 账户名
    static func account(for providerID: String) -> String {
        "llm-api-key.\(providerID.isEmpty ? "custom" : providerID)"
    }

    @discardableResult
    static func save(_ key: String, providerID: String) -> OSStatus {
        let base: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account(for: providerID)
        ]
        SecItemDelete(base as CFDictionary)
        guard !key.isEmpty else { return errSecSuccess }
        var query = base
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        query[kSecValueData as String] = Data(key.utf8)
        return SecItemAdd(query as CFDictionary, nil)
    }

    static func load(providerID: String) -> String? {
        if let key = read(account: account(for: providerID)) { return key }
        // 旧版本留下的单一槽位：只搬一次，搬完就删，避免每个服务商都读到同一个 Key
        if let legacy = read(account: legacyAccount) {
            save(legacy, providerID: providerID)
            SecItemDelete(baseQuery(account: legacyAccount) as CFDictionary)
            return legacy
        }
        return nil
    }

    private static func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    private static func read(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let text = String(data: data, encoding: .utf8),
              !text.isEmpty else { return nil }
        return text
    }
}
