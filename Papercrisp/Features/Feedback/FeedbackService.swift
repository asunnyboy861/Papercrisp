import Foundation

struct FeedbackRequest: Codable, Sendable {
    let name: String
    let email: String
    let subject: String
    let message: String
    let app_name: String
}

enum FeedbackError: LocalizedError {
    case invalidFields(String)
    case server(String)
    case network
    case fallbackFailed

    var errorDescription: String? {
        switch self {
        case .invalidFields(let message): return message
        case .server(let message): return message
        case .network, .fallbackFailed:
            return String(localized: "Something went wrong. Please check your connection and try again.")
        }
    }
}

enum FeedbackService {
    static func submit(name: String, email: String, subject: String, message: String, appName: String) async throws {
        let payload = FeedbackRequest(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            subject: subject.trimmingCharacters(in: .whitespacesAndNewlines),
            message: message.trimmingCharacters(in: .whitespacesAndNewlines),
            app_name: appName
        )
        do {
            try await send(payload, baseURL: LegalLinks.feedbackPrimary)
        } catch let error as FeedbackError {
            switch error {
            case .invalidFields, .server:
                throw error
            case .network, .fallbackFailed:
                do {
                    try await send(payload, baseURL: LegalLinks.feedbackBackup)
                } catch let backupError as FeedbackError {
                    throw backupError
                } catch {
                    throw FeedbackError.fallbackFailed
                }
            }
        } catch {
            do {
                try await send(payload, baseURL: LegalLinks.feedbackBackup)
            } catch {
                throw FeedbackError.fallbackFailed
            }
        }
    }

    private static func send(_ payload: FeedbackRequest, baseURL: URL) async throws {
        let url = baseURL.appendingPathComponent("api/feedback")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw FeedbackError.network }
        if (200...299).contains(http.statusCode) {
            return
        }
        if http.statusCode >= 500 {
            throw FeedbackError.network
        }
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let message = object["error"] as? String,
           !message.isEmpty {
            throw FeedbackError.server(message)
        }
        throw FeedbackError.server(String(localized: "Something went wrong. Please try again."))
    }
}
