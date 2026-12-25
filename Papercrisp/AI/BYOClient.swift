import Foundation

enum BYOProvider: String, Codable, CaseIterable, Identifiable, Sendable {
    case glm, openai, anthropic, gemini, deepseek, custom
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .glm: return "Z.ai / BigModel (GLM)"
        case .openai: return "OpenAI"
        case .anthropic: return "Anthropic Claude"
        case .gemini: return "Google Gemini"
        case .deepseek: return "DeepSeek"
        case .custom: return String(localized: "Custom (OpenAI-compatible)")
        }
    }

    var defaultConfig: BYOConfig {
        switch self {
        case .glm: return BYOConfig(provider: .glm, baseURL: "https://api.z.ai/api/paas/v4", model: "glm-5.3-flash", supportsVision: true)
        case .openai: return BYOConfig(provider: .openai, baseURL: "https://api.openai.com/v1", model: "gpt-4.1", supportsVision: true)
        case .anthropic: return BYOConfig(provider: .anthropic, baseURL: "https://api.anthropic.com/v1", model: "claude-sonnet-4-5", supportsVision: true)
        case .gemini: return BYOConfig(provider: .gemini, baseURL: "https://generativelanguage.googleapis.com/v1beta", model: "gemini-2.5-flash", supportsVision: true)
        case .deepseek: return BYOConfig(provider: .deepseek, baseURL: "https://api.deepseek.com/v1", model: "deepseek-chat", supportsVision: false)
        case .custom: return BYOConfig(provider: .custom, baseURL: "", model: "", supportsVision: true)
        }
    }
}

struct BYOConfig: Codable, Equatable, Sendable {
    var provider: BYOProvider
    var baseURL: String
    var model: String
    var supportsVision: Bool
}

struct BYORequest: Sendable {
    let system: String
    let userText: String
    var imagesJPEG: [Data] = []
    var jsonMode: Bool = true
    var maxTokens: Int = 8192
    var thinkingLevel: String = "low"
}

enum BYOError: LocalizedError {
    case notConfigured
    case invalidKey
    case rateLimited
    case badResponse
    case emptyContent
    case upstream(Int)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return String(localized: "Add your API key and model in Settings → AI Providers.")
        case .invalidKey:
            return String(localized: "Your API key was rejected. Check the key and try again.")
        case .rateLimited:
            return String(localized: "Your AI provider is rate limiting requests. Please try again later.")
        case .badResponse, .upstream:
            return String(localized: "Your AI provider returned an error. Check the Base URL and model.")
        case .emptyContent:
            return String(localized: "Your AI provider returned no result. Please try again.")
        }
    }
}

enum BYOConfigStore {
    private static let configKey = "byo.config"
    private static let alwaysKey = "byo.alwaysUseMyKey"
    private static var defaults: UserDefaults { .standard }

    static var config: BYOConfig? {
        get {
            guard let data = defaults.data(forKey: configKey) else { return nil }
            return try? JSONDecoder().decode(BYOConfig.self, from: data)
        }
        set {
            if let newValue, let data = try? JSONEncoder().encode(newValue) {
                defaults.set(data, forKey: configKey)
            } else {
                defaults.removeObject(forKey: configKey)
            }
        }
    }

    static var alwaysUseMyKey: Bool {
        get {
            if defaults.object(forKey: alwaysKey) == nil { return true }
            return defaults.bool(forKey: alwaysKey)
        }
        set { defaults.set(newValue, forKey: alwaysKey) }
    }

    static func keyAccount(_ provider: BYOProvider) -> String {
        "byo_key_\(provider.rawValue)"
    }

    static func apiKey(for provider: BYOProvider) -> String? {
        guard let key = KeychainHelper.readString(account: keyAccount(provider)), !key.isEmpty else { return nil }
        return key
    }

    static func saveKey(_ key: String, for provider: BYOProvider) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            KeychainHelper.delete(account: keyAccount(provider))
        } else {
            KeychainHelper.saveString(trimmed, account: keyAccount(provider))
        }
    }

    static func deleteKey(for provider: BYOProvider) {
        KeychainHelper.delete(account: keyAccount(provider))
    }

    static var activeKey: String? {
        guard let config else { return nil }
        return apiKey(for: config.provider)
    }

    static var hasUsableConfiguration: Bool {
        guard let config, !config.baseURL.trimmingCharacters(in: .whitespaces).isEmpty, !config.model.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        return activeKey != nil
    }

    static var maskedKey: String {
        guard let config, let key = apiKey(for: config.provider), key.count > 8 else {
            return activeKey == nil ? String(localized: "Not set") : String(localized: "Saved in Keychain")
        }
        return "••••••••" + key.suffix(4)
    }
}

actor BYOClient {
    private let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 150
        configuration.timeoutIntervalForResource = 180
        return URLSession(configuration: configuration)
    }()

    func testConnection(config: BYOConfig, key: String) async throws -> String {
        let request = BYORequest(system: "You are a connectivity test. Reply briefly.", userText: "Reply with exactly: OK", imagesJPEG: [], jsonMode: false, maxTokens: 4096, thinkingLevel: "low")
        let result = try await chat(request, config: config, key: key)
        return result.content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func chat(_ request: BYORequest, config: BYOConfig, key: String) async throws -> LLMResult {
        switch config.provider {
        case .openai, .deepseek, .custom, .glm:
            return try await openAICompatible(request, config: config, key: key)
        case .anthropic:
            return try await anthropic(request, config: config, key: key)
        case .gemini:
            return try await gemini(request, config: config, key: key)
        }
    }

    private func openAICompatible(_ request: BYORequest, config: BYOConfig, key: String) async throws -> LLMResult {
        let textContent: Any
        if request.imagesJPEG.isEmpty {
            textContent = request.userText
        } else {
            var parts: [[String: Any]] = [["type": "text", "text": request.userText]]
            for image in request.imagesJPEG {
                parts.append(["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(image.base64EncodedString())"]])
            }
            textContent = parts
        }
        var body: [String: Any] = [
            "model": config.model,
            "messages": [
                ["role": "system", "content": request.system],
                ["role": "user", "content": textContent]
            ],
            "temperature": 0.3,
            "max_tokens": request.maxTokens,
            "stream": false
        ]
        if config.provider == .glm {
            body["thinking"] = ["level": request.thinkingLevel]
        }
        if request.jsonMode && config.provider != .glm {
            body["response_format"] = ["type": "json_object"]
        }
        var url = URL(string: config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/")))!
        url.appendPathComponent("chat/completions")
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 150
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: urlRequest)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw mapStatus(code) }
        let dto = try JSONDecoder().decode(OpenAIChatDTO.self, from: data)
        guard let text = dto.choices.first?.message.content, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw BYOError.emptyContent
        }
        return LLMResult(content: text, model: config.model, tokensIn: dto.usage?.promptTokens ?? 0, tokensOut: dto.usage?.completionTokens ?? 0)
    }

    private func anthropic(_ request: BYORequest, config: BYOConfig, key: String) async throws -> LLMResult {
        var parts: [[String: Any]] = []
        for image in request.imagesJPEG {
            parts.append(["type": "image", "source": ["type": "base64", "media_type": "image/jpeg", "data": image.base64EncodedString()]])
        }
        parts.append(["type": "text", "text": request.userText])
        let body: [String: Any] = [
            "model": config.model,
            "max_tokens": request.maxTokens,
            "system": request.system,
            "messages": [["role": "user", "content": parts]]
        ]
        let base = config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + "/messages") else { throw BYOError.notConfigured }
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 150
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(key, forHTTPHeaderField: "x-api-key")
        urlRequest.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: urlRequest)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw mapStatus(code) }
        let dto = try JSONDecoder().decode(AnthropicDTO.self, from: data)
        let text = dto.content.compactMap { $0.type == "text" ? $0.text : nil }.joined()
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw BYOError.emptyContent }
        return LLMResult(content: text, model: config.model, tokensIn: dto.usage?.inputTokens ?? 0, tokensOut: dto.usage?.outputTokens ?? 0)
    }

    private func gemini(_ request: BYORequest, config: BYOConfig, key: String) async throws -> LLMResult {
        var parts: [[String: Any]] = [["text": request.userText]]
        for image in request.imagesJPEG {
            parts.append(["inline_data": ["mime_type": "image/jpeg", "data": image.base64EncodedString()]])
        }
        let body: [String: Any] = [
            "system_instruction": ["parts": [["text": request.system]]],
            "contents": [["role": "user", "parts": parts]],
            "generationConfig": [
                "temperature": 0.3,
                "maxOutputTokens": request.maxTokens,
                "responseMimeType": request.jsonMode ? "application/json" : "text/plain"
            ]
        ]
        let base = config.baseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let encodedKey = key.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "\(base)/models/\(config.model):generateContent?key=\(encodedKey)") else {
            throw BYOError.notConfigured
        }
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 150
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: urlRequest)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard code == 200 else { throw mapStatus(code) }
        let dto = try JSONDecoder().decode(GeminiDTO.self, from: data)
        let text = dto.candidates.first?.content.parts.compactMap(\.text).joined() ?? ""
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw BYOError.emptyContent }
        return LLMResult(content: text, model: config.model, tokensIn: dto.usageMetadata?.promptTokenCount ?? 0, tokensOut: dto.usageMetadata?.candidatesTokenCount ?? 0)
    }

    private func mapStatus(_ code: Int) -> BYOError {
        switch code {
        case 401, 403: return .invalidKey
        case 429: return .rateLimited
        default: return .upstream(code)
        }
    }
}

struct OpenAIChatDTO: Decodable {
    struct Choice: Decodable { let message: Msg }
    struct Msg: Decodable { let content: String? }
    struct Usage: Decodable {
        let promptTokens: Int?
        let completionTokens: Int?
        enum CodingKeys: String, CodingKey { case promptTokens = "prompt_tokens", completionTokens = "completion_tokens" }
    }
    let choices: [Choice]
    let usage: Usage?
}

struct AnthropicDTO: Decodable {
    struct Block: Decodable { let type: String; let text: String? }
    struct Usage: Decodable {
        let inputTokens: Int?
        let outputTokens: Int?
        enum CodingKeys: String, CodingKey { case inputTokens = "input_tokens", outputTokens = "output_tokens" }
    }
    let content: [Block]
    let usage: Usage?
}

struct GeminiDTO: Decodable {
    struct Candidate: Decodable { let content: Content }
    struct Content: Decodable { let parts: [Part] }
    struct Part: Decodable { let text: String? }
    struct Usage: Decodable {
        let promptTokenCount: Int?
        let candidatesTokenCount: Int?
    }
    let candidates: [Candidate]
    let usageMetadata: Usage?
}
