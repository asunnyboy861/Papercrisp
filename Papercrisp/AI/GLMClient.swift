import Foundation
import StoreKit

struct LLMResult: Sendable {
    let content: String
    let model: String
    let tokensIn: Int
    let tokensOut: Int
}

enum GLMError: LocalizedError {
    case proxyNotConfigured
    case rateLimited
    case badResponse
    case emptyContent
    case receiptRejected

    var errorDescription: String? {
        switch self {
        case .proxyNotConfigured:
            return String(localized: "Cloud AI isn't available right now. Add your own API key or try again later.")
        case .rateLimited:
            return String(localized: "Too many cloud requests right now. Please try again later.")
        case .badResponse:
            return String(localized: "The AI service is busy. Please try again.")
        case .emptyContent:
            return String(localized: "The AI returned no result. Your credit was refunded.")
        case .receiptRejected:
            return String(localized: "This is a Pro feature. Restore your purchase, subscribe, or add your own API key.")
        }
    }
}

final class GLMClient {
    static let shared = GLMClient()

    private let proxyURL = URL(string: "https://cramjam-api.calcs.top")!
    private let proxyFallbackURL = URL(string: "https://cramjam-proxy.iocompile67692.workers.dev")!
    private let model = "glm-5.3-flash"
    private let appId = "papercrisp"

    private let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 120
        configuration.timeoutIntervalForResource = 180
        return URLSession(configuration: configuration)
    }()

    private var proxyDevKey: String? {
        guard let url = Bundle.main.url(forResource: "GLMProxySecret", withExtension: "txt"),
              let raw = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let key = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return key.isEmpty ? nil : key
    }

    var hasDevKey: Bool { proxyDevKey != nil }

    private var userId: String {
        if let id = KeychainHelper.readString(account: "proxy_user_id"), !id.isEmpty { return id }
        let id = UUID().uuidString
        KeychainHelper.saveString(id, account: "proxy_user_id")
        return id
    }

    private func currentEntitlementJWS() async -> String? {
        let ids = [ProductCatalog.yearlyID, ProductCatalog.monthlyID, ProductCatalog.lifetimeID]
        for id in ids {
            guard let result = await Transaction.currentEntitlement(for: id) else { continue }
            if case .verified(let transaction) = result, transaction.revocationDate == nil {
                let jws = result.jwsRepresentation
                if !jws.isEmpty { return jws }
            }
        }
        return nil
    }

    func chat(messages: [[String: Any]], maxTokens: Int = 4096, jsonMode: Bool = true, thinkingLevel: String = "low") async throws -> LLMResult {
        var payload: [String: Any] = [
            "model": model,
            "messages": messages,
            "thinking": ["level": thinkingLevel],
            "max_tokens": max(maxTokens, 4096),
            "temperature": 0.3
        ]
        if jsonMode {
            payload["response_format"] = ["type": "json_object"]
        }
        var body: [String: Any] = [
            "appId": appId,
            "userId": userId,
            "payload": payload
        ]
        if let jws = await currentEntitlementJWS() {
            body["appTransaction"] = jws
        } else if let devKey = proxyDevKey {
            body["devKey"] = devKey
        } else {
            throw GLMError.proxyNotConfigured
        }
        return try await sendWithFallback(payload: body)
    }

    func chatWithImage(base64JPEG: String, systemPrompt: String, userText: String, maxTokens: Int = 8192, jsonMode: Bool = true, thinkingLevel: String = "low") async throws -> LLMResult {
        let content: [[String: Any]] = [
            ["type": "text", "text": userText.isEmpty ? systemPrompt : systemPrompt + "\n\n" + userText],
            ["type": "image_url", "image_url": ["url": "data:image/jpeg;base64,\(base64JPEG)"]]
        ]
        return try await chat(messages: [["role": "user", "content": content]], maxTokens: max(maxTokens, 8192), jsonMode: jsonMode, thinkingLevel: thinkingLevel)
    }

    private func sendWithFallback(payload: [String: Any]) async throws -> LLMResult {
        do {
            return try await send(url: proxyURL, payload: payload)
        } catch let error as GLMError {
            switch error {
            case .badResponse, .emptyContent:
                return try await send(url: proxyFallbackURL, payload: payload)
            default:
                throw error
            }
        } catch {
            if error is URLError {
                return try await send(url: proxyFallbackURL, payload: payload)
            }
            throw error
        }
    }

    private func send(url: URL, payload: [String: Any]) async throws -> LLMResult {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw GLMError.badResponse }
        switch http.statusCode {
        case 200:
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let message = choices.first?["message"] as? [String: Any],
                  let content = message["content"] as? String,
                  !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw GLMError.emptyContent
            }
            if let finish = choices.first?["finish_reason"] as? String, finish == "length" {
                throw GLMError.emptyContent
            }
            let usage = json["usage"] as? [String: Any]
            let promptTokens = usage?["prompt_tokens"] as? Int ?? 0
            let completionTokens = usage?["completion_tokens"] as? Int ?? 0
            let returnedModel = json["model"] as? String ?? model
            return LLMResult(content: content, model: returnedModel, tokensIn: promptTokens, tokensOut: completionTokens)
        case 401:
            throw GLMError.receiptRejected
        case 429:
            throw GLMError.rateLimited
        case 402:
            throw GLMError.receiptRejected
        default:
            throw GLMError.badResponse
        }
    }
}
