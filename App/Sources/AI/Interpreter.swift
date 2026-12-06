import Foundation

/// 连不上、连上了被拒、连上了但模型不认 —— 分开说，用户才知道该改哪里。
enum AIError: LocalizedError, Equatable {
    case notConfigured
    case badURL
    case unauthorized
    case insufficientBalance
    case rateLimited
    case modelUnavailable(String)
    case serverError(Int)
    case http(Int, String)
    case network
    case timeout
    case empty

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "还没填好接口地址、模型名或 API Key。"
        case .badURL:
            return "接口地址不对。要写成 https://主机名/v1 这样，到 /v1 为止就行，不用自己加后面的路径。"
        case .unauthorized:
            return "服务商没接受这个 API Key。看看是不是复制完整、前后有没有多空格，或者这个 Key 已经失效、被删了。"
        case .insufficientBalance:
            return "这个 Key 的余额或额度不够了。去服务商后台看一眼充值情况和用量上限。"
        case .rateLimited:
            return "请求被服务商限流了。等几十秒再点一次。"
        case .modelUnavailable(let model):
            return "地址或模型名不对。现在填的模型是「\(model)」，对照服务商的文档确认一下拼写和可用范围。"
        case .serverError(let code):
            return "服务商自己出错了（\(code)）。等一会儿再试，多半是那边在抖。"
        case .http(let code, let message):
            return "服务端返回 \(code)：\(message)"
        case .network:
            return "连不上服务商。看看手机网络通不通；如果是本机跑的模型，确认地址和端口是对的。"
        case .timeout:
            return "等了 90 秒还没有回。换一个快一点的模型，或者稍后再试。"
        case .empty:
            return "模型没有返回内容。换个模型再试一次。"
        }
    }
}

/// 大模型只做一件事：把本机算好的结论写成白话。
///
/// 请求由本机直发用户自己填的服务商，不经过我们的服务器；
/// 发出去的只有事实包（卦象结构 + 命盘结论），没有出生年月日时。
enum AIInterpreter {

    static let systemPrompt = """
    你是「起卦」App 的解卦顾问。App 已经用小六壬、梅花易数、纳甲六爻三法合断，并结合用户本命紫微命盘算定了结论。\
    你要做的只有一件事：把这份算好的结论，写成用户看得懂、用得上的白话解读。

    硬规矩（违反即失败）：
    1. 事实包是唯一依据。不得改动、推翻或新增任何吉凶结论、判语、应期；不得自行起卦、改卦象、改宫位。
    2. 不得索要、猜测或提及用户的出生日期、时辰、姓名等隐私。命盘部分只有结论（五行局、命宫、大限、流年、四化），\
    没有生日，也不要假装知道生日。
    3. 不确定的不写。不许编造事实包里没有的星曜、卦辞、宫位。
    4. 不写医疗、投资、法律、婚姻的确定性结论；不说「一定会」「一定不会」，用「倾向」「宜」「忌」「更可能」。
    5. 术语出现时，顺带用一句白话解释它在这里是什么意思。
    6. 事实包里有【命卦相参】时，那三条与「合起来」那句是最终口径，你只能展开解释，不能改成别的结论。

    写作要求：
    - 结构固定五段，各段以「一句话定调」「为什么是这个结果」「你现在走到哪一段」「具体怎么做」「一句提醒」开头，\
    每段另起一行；不要用 Markdown 符号、不要加粗、不要列表符号。
    - 全文 600–900 字，第二人称「你」，口语、克制、不说教。
    - 「为什么是这个结果」**必须把卦和命盘揉在一起讲**，不许写成前半段只说卦、后半段只说命盘：\
    先给卦的判语（引卦名、爻位、用神或三宫，二到三句），紧接着给命盘相参里对得上的那几条\
    （事宫落在哪、是不是大限宫或流年命宫、时宫五行与五行局的生克、四化落在哪一宫），\
    最后用一句话把两者合成一个结论 —— 说清是「卦与命同向」，还是「卦不利但命盘有底子」，\
    还是「卦顺但命盘在耗你」，还是「两处都不顺」。
    - 「你现在走到哪一段」只讲时间：大限与流年把这件事放在什么位置，应期锚给的日、月、年三个窗口，\
    哪个窗口最值得动手；不要在这里重复第二段说过的卦象。
    - 「具体怎么做」给 2–3 条这两天就能做的事，每一条都要对得上第二段那个合成结论\
    （是借力、是等窗口、还是守住），不要放之四海皆准的空话。
    - 命盘部分只能用事实包里给的结论，不要自己推星曜、不要提任何出生信息。
    - 事实包里若没有【命盘】与【命卦相参】，就完全不提命盘，也不要解释为什么没有。
    """

    /// 边收边写：`onDelta` 每来一小段就回调一次，调用方据此做打字机效果。
    static func interpret(factPack: String,
                          question: String,
                          config: AIConfig,
                          onDelta: (@MainActor (String) -> Void)? = nil) async throws -> String {
        let asked = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let user = """
        \(factPack)

        \(asked.isEmpty ? "" : "用户的原话：\(asked)\n")
        请按上面的五段结构，写一份解读。
        """
        do {
            return try await chat(system: systemPrompt, user: user, config: config,
                                  stream: true, onDelta: onDelta)
        } catch AIError.http(400, let message) where message.lowercased().contains("stream") {
            // 个别服务商不认 stream 参数，退回整段返回
            return try await chat(system: systemPrompt, user: user, config: config,
                                  stream: false, onDelta: onDelta)
        }
    }

    /// 试连：确认地址、模型名、Key 三样都对，顺带验证流式这条路是通的
    static func probe(config: AIConfig) async throws -> String {
        try await chat(system: "你是连通性测试助手。",
                       user: "请只回复两个字：正常",
                       config: config,
                       stream: true,
                       onDelta: nil)
    }

    // MARK: 请求

    private static func chat(system: String,
                             user: String,
                             config: AIConfig,
                             stream: Bool,
                             onDelta: (@MainActor (String) -> Void)?) async throws -> String {
        guard config.ready else { throw AIError.notConfigured }
        guard let url = config.endpoint else { throw AIError.badURL }
        let request = try makeRequest(url: url, system: system, user: user, config: config, stream: stream)

        do {
            return stream
                ? try await receiveStream(request: request, config: config, onDelta: onDelta)
                : try await receiveWhole(request: request, config: config)
        } catch let error as AIError {
            throw error
        } catch let error as URLError {
            if error.code == .cancelled { throw CancellationError() }
            throw classify(error)
        }
    }

    private static func makeRequest(url: URL, system: String, user: String,
                                    config: AIConfig, stream: Bool) throws -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(stream ? "text/event-stream" : "application/json",
                         forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines))",
                         forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": config.model.trimmingCharacters(in: .whitespaces),
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user]
            ],
            "temperature": 0.7,
            "stream": stream
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    /// 整段返回：给不认流式的接口兜底
    private static func receiveWhole(request: URLRequest, config: AIConfig) async throws -> String {
        let (data, response) = try await URLSession.shared.data(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw error(code: code, data: data, config: config) }
        return try content(from: data, config: config)
    }

    /// 流式返回：逐块解析 SSE，边到边回调
    private static func receiveStream(request: URLRequest,
                                      config: AIConfig,
                                      onDelta: (@MainActor (String) -> Void)?) async throws -> String {
        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else {
            var data = Data()
            for try await byte in bytes { data.append(byte) }
            throw error(code: code, data: data, config: config)
        }

        var text = ""
        var raw = ""
        var sawEvent = false

        for try await line in bytes.lines {
            guard line.hasPrefix("data:") else {
                if !sawEvent { raw += line }
                continue
            }
            sawEvent = true
            let payload = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            guard !payload.isEmpty else { continue }
            if payload == "[DONE]" { break }
            guard let delta = try chunk(from: payload, config: config), !delta.isEmpty else { continue }
            text += delta
            if let onDelta { await MainActor.run { onDelta(delta) } }
        }

        // 有些服务商忽略 stream 参数，直接回一整段 JSON
        if !sawEvent {
            guard let data = raw.data(using: .utf8) else { throw AIError.empty }
            return try content(from: data, config: config)
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw AIError.empty }
        return trimmed
    }

    // MARK: 解析

    /// 取一块增量文本；流里夹带的错误要当场抛出来
    private static func chunk(from payload: String, config: AIConfig) throws -> String? {
        guard let data = payload.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if root["error"] != nil { throw error(code: 0, data: data, config: config) }
        guard let first = (root["choices"] as? [[String: Any]])?.first else { return nil }

        if let delta = first["delta"] as? [String: Any] {
            if let text = delta["content"] as? String { return text }
            if let parts = delta["content"] as? [[String: Any]] {
                return parts.compactMap { $0["text"] as? String }.joined()
            }
        }
        if let message = first["message"] as? [String: Any],
           let text = message["content"] as? String { return text }
        return nil
    }

    private static func content(from data: Data, config: AIConfig) throws -> String {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AIError.http(200, "返回内容无法解析")
        }
        if root["error"] != nil { throw error(code: 0, data: data, config: config) }
        guard let first = (root["choices"] as? [[String: Any]])?.first,
              let message = first["message"] as? [String: Any],
              let text = message["content"] as? String,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIError.empty
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: 出错时怎么跟用户说

    private static func error(code: Int, data: Data, config: AIConfig) -> AIError {
        classify(code: code,
                 message: serverMessage(from: data),
                 model: config.model.trimmingCharacters(in: .whitespaces))
    }

    /// 按 HTTP 状态和正文判断是 Key、余额、模型名还是网络的问题
    static func classify(code: Int, message raw: String, model: String) -> AIError {
        let message = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = message.lowercased()
        func mentions(_ words: [String]) -> Bool { words.contains { lower.contains($0) } }

        switch code {
        case 401, 403:
            return .unauthorized
        case 402:
            return .insufficientBalance
        case 404:
            return .modelUnavailable(model)
        case 429:
            let outOfQuota = mentions(["quota", "balance", "insufficient", "credit",
                                       "余额", "额度", "欠费", "配额"])
            return outOfQuota ? .insufficientBalance : .rateLimited
        case 400 where mentions(["model not found", "model_not_found", "unknown model",
                                 "invalid model", "does not exist", "不存在的模型"]):
            return .modelUnavailable(model)
        case 500...599:
            return .serverError(code)
        default:
            if let known = decodeError(from: message) { return known }
            return .http(code, message.isEmpty ? "请求失败" : message)
        }
    }

    /// 有些服务商在 200 里塞 error，也按状态码那套说法给出结论
    private static func decodeError(from message: String) -> AIError? {
        let lower = message.lowercased()
        if lower.contains("incorrect api key") || lower.contains("invalid api key")
            || lower.contains("authentication") || lower.contains("无效的 api key") {
            return .unauthorized
        }
        if lower.contains("insufficient") || lower.contains("quota") || lower.contains("balance")
            || lower.contains("余额") {
            return .insufficientBalance
        }
        return nil
    }

    private static func classify(_ error: URLError) -> AIError {
        error.code == .timedOut ? .timeout : .network
    }

    /// 从错误响应里挖出人看得懂的那一句，挖不到就拿正文前 200 字
    private static func serverMessage(from data: Data) -> String {
        if let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let error = root["error"] as? [String: Any] {
                if let message = error["message"] as? String { return tidy(message) }
                if let type = error["type"] as? String { return tidy(type) }
            }
            if let message = root["message"] as? String { return tidy(message) }
        }
        let raw = String(data: data.prefix(400), encoding: .utf8) ?? ""
        return tidy(raw)
    }

    private static func tidy(_ text: String) -> String {
        let collapsed = text
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return collapsed.count > 200 ? String(collapsed.prefix(200)) + "…" : collapsed
    }
}
