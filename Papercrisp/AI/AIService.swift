import Foundation

struct AIScopePage: Sendable, Identifiable {
    let index: Int
    let text: String
    var id: Int { index }
}

struct AIScopeDocument: Sendable, Identifiable {
    let id: UUID
    let title: String
    let pages: [AIScopePage]
}

struct AIAnswer: Sendable {
    let text: String
    let citations: [String]
    let engine: EngineTag
    let model: String
    let tokensIn: Int
    let tokensOut: Int
    let creditsSpent: Int
}

enum AIError: LocalizedError {
    case insufficientCredits
    case notConfigured
    case emptyInput
    case invalidResponse
    case provider(String)

    var errorDescription: String? {
        switch self {
        case .insufficientCredits:
            return String(localized: "You're out of AI credits. Get Pro, buy a pack, or use your own API key.")
        case .notConfigured:
            return String(localized: "Cloud AI isn't available right now. Add your own API key in Settings.")
        case .emptyInput:
            return String(localized: "There isn't enough readable text on this page yet.")
        case .invalidResponse:
            return String(localized: "The AI couldn't read this page. Your credit was refunded.")
        case .provider(let message):
            return message
        }
    }
}

@MainActor
final class AIService {
    static let shared = AIService()

    private let glm = GLMClient.shared
    private let byo = BYOClient()
    private let purchase = PurchaseManager.shared

    func cloudPathDescription() -> String {
        if purchase.isPro, BYOConfigStore.hasUsableConfiguration, BYOConfigStore.alwaysUseMyKey {
            return String(localized: "Your API key")
        }
        return "GLM-5.3-Flash"
    }

    func ask(question: String, scope: [AIScopeDocument], deep: Bool, primaryDocumentID: UUID) async throws -> AIAnswer {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw AIError.emptyInput }
        if !deep {
            return localAnswer(question: trimmed, scope: scope)
        }
        guard !scope.isEmpty else { throw AIError.emptyInput }
        let cost = CreditCost.cost(for: "ask", scopeCount: scope.count)
        let system = """
        You answer questions about the user's scanned documents. Use ONLY facts present in the provided document text. Never invent amounts, dates, names, or clauses. Return ONLY valid JSON with this exact shape: {"answer":"string","citations":["<document UUID>#<page number>"]}. Cite every claim using the document UUID and the 1-based page number n shown in the <p n=""> tags. If the answer is not in the documents, say you couldn't find it and return an empty citations array. Keep the answer under 180 words. If the question concerns medical, legal, or tax matters, end with: Not professional advice.
        """
        let userText = buildScopeText(scope: scope, question: trimmed)
        let images: [Data] = []
        return try await runCloud(task: "ask", cost: cost, system: system, userText: userText, imagesJPEG: images, primaryDocumentID: primaryDocumentID, scope: scope, maxTokens: 8192, thinkingLevel: "low")
    }

    func contractCheck(document: AIScopeDocument, imageBase64: String?) async throws -> AIAnswer {
        guard !document.pages.map(\.text).joined().trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || imageBase64 != nil else {
            throw AIError.emptyInput
        }
        let cost = CreditCost.cost(for: "contract", scopeCount: 1)
        let system = """
        You review a scanned contract for a US reader. Identify the 3 most important clauses, the top risks, and missing or unusual protections. Return ONLY valid JSON: {"answer":"string","citations":["<document UUID>#<page number>"]}. Write the answer as at most 5 short bullet lines starting with "• ". Cite the page number for each point. End with the exact sentence: Not legal advice.
        """
        let userText = buildScopeText(scope: [document], question: "Review this contract: key clauses, risks, and missing terms.")
        let images = imageData(from: imageBase64)
        return try await runCloud(task: "contract", cost: cost, system: system, userText: userText, imagesJPEG: images, primaryDocumentID: document.id, scope: [document], maxTokens: 8192, thinkingLevel: "high")
    }

    func translate(document: AIScopeDocument, targetLanguage: String, imageBase64: String?) async throws -> AIAnswer {
        guard !document.pages.map(\.text).joined().trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || imageBase64 != nil else {
            throw AIError.emptyInput
        }
        let cost = CreditCost.cost(for: "translate", scopeCount: 1)
        let system = """
        You translate scanned document text into \(targetLanguage). Preserve the original layout order, numbers, dates, and names. Do not add commentary. Return ONLY valid JSON: {"answer":"string","citations":[]}. Put the full translation in answer.
        """
        let userText = buildScopeText(scope: [document], question: "Translate this document into \(targetLanguage).")
        let images = imageData(from: imageBase64)
        return try await runCloud(task: "translate", cost: cost, system: system, userText: userText, imagesJPEG: images, primaryDocumentID: document.id, scope: [document], maxTokens: 8192, thinkingLevel: "low")
    }

    private func imageData(from base64: String?) -> [Data] {
        guard let base64, let data = Data(base64Encoded: base64) else { return [] }
        return [data]
    }

    private func buildScopeText(scope: [AIScopeDocument], question: String) -> String {
        var output = "QUESTION: \(question)\n\nDOCUMENTS:\n"
        var budget = 60_000
        for document in scope {
            output += "<doc id=\"\(document.id.uuidString)\" title=\"\(document.title)\">\n"
            for page in document.pages {
                let text = String(page.text.prefix(max(0, min(12_000, budget))))
                guard budget > 0 else { break }
                output += "<p n=\"\(page.index)\">\(text)</p>\n"
                budget -= text.count
            }
            output += "</doc>\n"
        }
        return output
    }

    private func runCloud(task: String, cost: Int, system: String, userText: String, imagesJPEG: [Data], primaryDocumentID: UUID, scope: [AIScopeDocument], maxTokens: Int, thinkingLevel: String) async throws -> AIAnswer {
        let byoConfig = BYOConfigStore.config
        let byoKey = BYOConfigStore.activeKey
        let useBYO = purchase.isPro && BYOConfigStore.alwaysUseMyKey && byoConfig != nil && byoKey != nil
        if !useBYO {
            guard purchase.credits >= cost else { throw AIError.insufficientCredits }
            guard purchase.spendCredits(cost) else { throw AIError.insufficientCredits }
        }
        let debited = !useBYO
        let engine: EngineTag = useBYO ? .byo : .glm
        let result: LLMResult
        do {
            if useBYO, let config = byoConfig, let key = byoKey {
                let request = BYORequest(system: system, userText: userText, imagesJPEG: imagesJPEG, jsonMode: true, maxTokens: maxTokens, thinkingLevel: thinkingLevel)
                result = try await byo.chat(request, config: config, key: key)
            } else {
                if imagesJPEG.isEmpty {
                    let messages: [[String: Any]] = [
                        ["role": "system", "content": system],
                        ["role": "user", "content": userText]
                    ]
                    result = try await glm.chat(messages: messages, maxTokens: maxTokens, jsonMode: true, thinkingLevel: thinkingLevel)
                } else {
                    let base64 = imagesJPEG[0].base64EncodedString()
                    result = try await glm.chatWithImage(base64JPEG: base64, systemPrompt: system, userText: userText, maxTokens: maxTokens, jsonMode: true, thinkingLevel: thinkingLevel)
                }
            }
        } catch {
            if debited { purchase.refundCredits(cost) }
            let message = (error as? LocalizedError)?.errorDescription ?? String(localized: "The AI service is busy. Please try again.")
            log(task: task, engine: engine, model: useBYO ? (byoConfig?.model ?? "BYO") : "glm-5.3-flash", tokensIn: 0, tokensOut: 0, cost: debited ? cost : 0, status: "refunded", documentID: primaryDocumentID, note: message)
            throw AIError.provider(message)
        }
        let parsed: (answer: String, citations: [String])
        do {
            parsed = try parseAnswer(result.content)
        } catch {
            if debited { purchase.refundCredits(cost) }
            log(task: task, engine: engine, model: result.model, tokensIn: result.tokensIn, tokensOut: result.tokensOut, cost: debited ? cost : 0, status: "refunded", documentID: primaryDocumentID, note: "invalid_json")
            throw AIError.invalidResponse
        }
        let validScopeIDs = Set(scope.map(\.id.uuidString))
        let citations = parsed.citations.filter { citation in
            let parts = citation.split(separator: "#", maxSplits: 1).map(String.init)
            guard parts.count == 2, validScopeIDs.contains(parts[0]), let page = Int(parts[1]) else { return false }
            return scope.first(where: { $0.id.uuidString == parts[0] })?.pages.contains(where: { $0.index == page }) ?? false
        }
        log(task: task, engine: engine, model: result.model, tokensIn: result.tokensIn, tokensOut: result.tokensOut, cost: debited ? cost : 0, status: "ok", documentID: primaryDocumentID, note: "")
        return AIAnswer(text: parsed.answer, citations: citations, engine: engine, model: result.model, tokensIn: result.tokensIn, tokensOut: result.tokensOut, creditsSpent: debited ? cost : 0)
    }

    private func log(task: String, engine: EngineTag, model: String, tokensIn: Int, tokensOut: Int, cost: Int, status: String, documentID: UUID, note: String) {
        NotificationCenter.default.post(name: .papercrispProvenanceNeeded, object: nil, userInfo: ["task": task, "engine": engine.rawValue, "model": model, "tokensIn": tokensIn, "tokensOut": tokensOut, "cost": cost, "status": status, "documentID": documentID, "note": note])
    }

    private func parseAnswer(_ raw: String) throws -> (answer: String, citations: [String]) {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("```") {
            if let firstNewline = cleaned.firstIndex(of: "\n") {
                cleaned = String(cleaned[cleaned.index(after: firstNewline)...])
            }
            if cleaned.hasSuffix("```") {
                cleaned = String(cleaned.dropLast(3))
            }
            cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if !cleaned.hasPrefix("{"), let start = cleaned.firstIndex(of: "{"), let end = cleaned.lastIndex(of: "}") {
            cleaned = String(cleaned[start...end])
        }
        guard let data = cleaned.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let answer = object["answer"] as? String,
              !answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIError.invalidResponse
        }
        var citations: [String] = []
        if let rawCitations = object["citations"] as? [Any] {
            for item in rawCitations {
                if let string = item as? String {
                    citations.append(string)
                } else if let dict = item as? [String: Any] {
                    let doc = (dict["doc"] as? String) ?? (dict["docId"] as? String) ?? (dict["document"] as? String) ?? ""
                    let pageValue = dict["page"] as? Int ?? Int(dict["page"] as? String ?? "") ?? 0
                    if !doc.isEmpty, pageValue > 0 {
                        citations.append("\(doc)#\(pageValue)")
                    }
                }
            }
        }
        return (answer.trimmingCharacters(in: .whitespacesAndNewlines), citations)
    }

    func localAnswer(question: String, scope: [AIScopeDocument]) -> AIAnswer {
        let tokens = significantTokens(question)
        let loweredQuestion = question.lowercased()
        let asksMoney = ["how much", "total", "cost", "spend", "spent", "paid", "price", "amount", "bill"].contains { loweredQuestion.contains($0) }
        let asksDate = ["when", "date", "what day"].contains { loweredQuestion.contains($0) }
        struct Candidate {
            let text: String
            let score: Double
            let docID: UUID
            let pageIndex: Int
            let isDirect: Bool
        }
        var candidates: [Candidate] = []
        for document in scope {
            let titleLower = document.title.lowercased()
            let titleMatches = tokens.filter { titleLower.contains($0) }.count
            for page in document.pages {
                let pageLower = page.text.lowercased()
                let pageMatches = tokens.filter { pageLower.contains($0) }.count
                let sentences = splitSentences(page.text)
                for sentence in sentences {
                    let lower = sentence.lowercased()
                    var score = 0.0
                    for token in tokens where lower.contains(token) { score += 1.0 }
                    if !loweredQuestion.isEmpty && lower.contains(loweredQuestion) { score += 3.0 }
                    if asksMoney, sentence.rangeOfCharacter(from: .decimalDigits) != nil, lower.contains(where: { $0.isCurrencySymbol }) || ["total", "amount", "due", "price"].contains(where: { lower.contains($0) }) {
                        score += 1.2
                    }
                    if score > 0 {
                        score += Double(titleMatches) * 0.25
                        candidates.append(Candidate(text: sentence, score: score, docID: document.id, pageIndex: page.index, isDirect: false))
                    }
                }
                if pageMatches > 0 || titleMatches > 0 {
                    if asksMoney, let total = TextExtraction.total(from: page.text) {
                        candidates.append(Candidate(text: String(format: String(localized: "Total: $%@"), total), score: 3.5 + Double(pageMatches) + Double(titleMatches), docID: document.id, pageIndex: page.index, isDirect: true))
                    }
                    if asksDate, let date = TextExtraction.dateString(from: page.text) {
                        candidates.append(Candidate(text: String(format: String(localized: "Date: %@"), date), score: 3.2 + Double(pageMatches), docID: document.id, pageIndex: page.index, isDirect: true))
                    }
                }
            }
        }
        candidates.sort { $0.score > $1.score }
        var selected: [Candidate] = []
        if (asksMoney || asksDate), let direct = candidates.first(where: { $0.isDirect }) {
            selected = [direct]
        } else {
            var seen = Set<String>()
            for candidate in candidates {
                let key = candidate.text.lowercased().trimmingCharacters(in: .punctuationCharacters)
                if seen.contains(key) { continue }
                if selected.count >= 3 { break }
                seen.insert(key)
                selected.append(candidate)
            }
        }
        guard !selected.isEmpty else {
            return AIAnswer(text: String(localized: "I couldn't find that in your scanned documents. Try rephrasing, or turn on Deep AI for a smarter answer."), citations: [], engine: .local, model: "on-device", tokensIn: 0, tokensOut: 0, creditsSpent: 0)
        }
        var answerParts: [String] = []
        var citations: [String] = []
        for candidate in selected {
            let trimmed = candidate.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            answerParts.append(String(trimmed.prefix(260)))
            let citation = "\(candidate.docID.uuidString)#\(candidate.pageIndex)"
            if !citations.contains(citation) { citations.append(citation) }
        }
        let disclaimer = needsDisclaimer(question) ? " " + String(localized: "Not professional advice.") : ""
        let answer = String(answerParts.joined(separator: " ").prefix(650)) + disclaimer
        return AIAnswer(text: answer, citations: citations, engine: .local, model: "on-device", tokensIn: 0, tokensOut: 0, creditsSpent: 0)
    }

    private func needsDisclaimer(_ text: String) -> Bool {
        let lower = text.lowercased()
        return ["medical", "doctor", "diagnosis", "legal", "contract", "lawsuit", "tax", "irs", "deductible", "lawyer"].contains { lower.contains($0) }
    }

    private func significantTokens(_ question: String) -> [String] {
        let stopwords: Set<String> = ["the", "a", "an", "is", "are", "was", "were", "be", "to", "of", "in", "on", "for", "and", "or", "what", "when", "where", "who", "how", "why", "does", "do", "did", "my", "i", "me", "this", "that", "it", "from", "with", "at", "about", "any", "any", "can", "you", "tell", "please", "much", "many", "there"]
        let pieces = question.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { $0.count > 1 && !stopwords.contains($0) }
        var result: [String] = []
        for piece in pieces {
            var normalized = piece
            if normalized.count > 3 && normalized.hasSuffix("s") {
                normalized.removeLast()
            }
            if !result.contains(normalized) { result.append(normalized) }
        }
        return result
    }

    private func splitSentences(_ text: String) -> [String] {
        text.components(separatedBy: CharacterSet(charactersIn: ".!?\n\r"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count >= 2 }
    }
}

extension Notification.Name {
    static let papercrispProvenanceNeeded = Notification.Name("papercrispProvenanceNeeded")
}
