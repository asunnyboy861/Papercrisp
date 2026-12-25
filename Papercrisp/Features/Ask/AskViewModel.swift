import Foundation
import SwiftUI

@MainActor
final class AskViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var input: String = ""
    @Published var isAsking: Bool = false
    @Published var errorMessage: String?
    @Published var needsUpgrade: Bool = false
    @Published var deepAI: Bool = false
    @Published var selectedDocumentIDs: Set<UUID> = []
    @Published var isLoadingHistory: Bool = false

    private var threadID: UUID {
        if let raw = UserDefaults.standard.string(forKey: "ask.threadID"), let id = UUID(uuidString: raw) {
            return id
        }
        let id = UUID()
        UserDefaults.standard.set(id.uuidString, forKey: "ask.threadID")
        return id
    }

    func load(store: DocumentStore) {
        messages = store.messages(threadID: threadID)
    }

    func clear(store: DocumentStore) {
        store.clearMessages(threadID: threadID)
        messages = []
        errorMessage = nil
        needsUpgrade = false
    }

    func askSuggested(_ question: String, store: DocumentStore, allDocuments: [Document], purchase: PurchaseManager) async {
        input = question
        await send(store: store, allDocuments: allDocuments, purchase: purchase)
    }

    func send(store: DocumentStore, allDocuments: [Document], purchase: PurchaseManager) async {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isAsking else { return }
        let activeDocs = allDocuments.filter { $0.deletedAt == nil }
        let scopeDocs = activeDocs.filter { selectedDocumentIDs.isEmpty || selectedDocumentIDs.contains($0.id) }
        guard !scopeDocs.isEmpty else {
            errorMessage = String(localized: "Scan or import a document first.")
            return
        }
        let scope: [AIScopeDocument] = scopeDocs.map { document in
            let pages = store.pages(for: document).map { AIScopePage(index: $0.index + 1, text: $0.ocrText) }
            return AIScopeDocument(id: document.id, title: document.title, pages: pages)
        }
        let hasText = scope.contains { document in
            document.pages.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        }
        guard hasText else {
            errorMessage = String(localized: "There isn't enough readable text yet. Re-run OCR or try another document.")
            return
        }
        let documentIDs = scopeDocs.map(\.id)
        store.saveMessage(threadID: threadID, documentIDs: documentIDs, role: "user", content: trimmed, citations: [], engine: .local)
        messages = store.messages(threadID: threadID)
        input = ""
        errorMessage = nil
        needsUpgrade = false
        isAsking = true
        let useDeep = deepAI
        defer { isAsking = false }
        do {
            let answer = try await AIService.shared.ask(question: trimmed, scope: scope, deep: useDeep, primaryDocumentID: documentIDs[0])
            store.saveMessage(threadID: threadID, documentIDs: documentIDs, role: "assistant", content: answer.text, citations: answer.citations, engine: answer.engine)
            messages = store.messages(threadID: threadID)
            purchase.refreshCredits()
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? String(localized: "The AI service is busy. Please try again.")
            errorMessage = message
            let hints = ["credits", "Pro feature", "API key", "Restore", "subscribe"]
            needsUpgrade = hints.contains { message.localizedCaseInsensitiveContains($0) }
        }
    }
}
