import SwiftUI
import UIKit

enum DetailAIMode: String, Identifiable {
    case translate, contract
    var id: String { rawValue }

    var title: String {
        switch self {
        case .translate: return String(localized: "Translate")
        case .contract: return String(localized: "Contract check")
        }
    }
}

struct AIDetailSheetView: View {
    let document: Document
    let pages: [Page]
    let mode: DetailAIMode

    @EnvironmentObject private var purchaseManager: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @State private var targetLanguage: String = "Spanish"
    @State private var isLoading = false
    @State private var answer: AIAnswer?
    @State private var errorMessage: String?
    @State private var needsUpgrade = false
    @State private var showPaywall = false
    @State private var showCopyNotice = false

    private let languages = ["Spanish", "French", "German", "Chinese (Simplified)", "Japanese", "Korean", "Portuguese", "English"]

    private var cost: Int {
        CreditCost.cost(for: mode == .translate ? "translate" : "contract", scopeCount: 1)
    }

    private var scopeDocument: AIScopeDocument {
        AIScopeDocument(id: document.id, title: document.title, pages: pages.map { AIScopePage(index: $0.index + 1, text: $0.ocrText) })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard
                    controlsCard
                    if let errorMessage {
                        VStack(spacing: 8) {
                            CrispBanner(text: errorMessage, style: .error)
                            if needsUpgrade {
                                Button {
                                    showPaywall = true
                                } label: {
                                    Text("Get Pro or credits")
                                }
                                .buttonStyle(CrispPrimaryButtonStyle())
                            }
                        }
                    }
                    if isLoading {
                        VStack(spacing: 12) {
                            ProgressView().controlSize(.large).tint(Color.crispCobalt)
                            Text(mode == .contract ? String(localized: "Reviewing key clauses…") : String(localized: "Translating this page…"))
                                .font(.subheadline)
                                .foregroundStyle(Color.crispInkSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .crispCard()
                    }
                    if let answer {
                        resultCard(answer)
                    }
                }
                .padding(20)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.pageBackground.ignoresSafeArea())
            .navigationTitle(Text(mode.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(contextTitle: String(localized: "Unlock cloud AI"), contextSubtitle: String(localized: "Pro adds 60 AI credits every month. Lifetime adds BYO API keys; credit packs never expire."))
                    .environmentObject(purchaseManager)
            }
            .overlay(alignment: .top) {
                if showCopyNotice {
                    CrispBanner(text: String(localized: "Copied to clipboard."), style: .success)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: mode == .translate ? "character.book.closed.fill" : "doc.text.magnifyingglass")
                    .font(.title3)
                    .foregroundStyle(Color.crispCobalt)
                    .frame(width: 42, height: 42)
                    .background(Color.crispCobalt.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(document.title)
                        .font(.headline)
                        .foregroundStyle(Color.crispInk)
                        .lineLimit(2)
                    Text(mode == .translate ? String(localized: "Translate the readable text on this document.") : String(localized: "Get key clauses, risks, and missing terms in plain English."))
                        .font(.caption)
                        .foregroundStyle(Color.crispInkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                Label(AIService.shared.cloudPathDescription(), systemImage: "cloud.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispInkSecondary)
                if !(purchaseManager.isPro && BYOConfigStore.hasUsableConfiguration && BYOConfigStore.alwaysUseMyKey) {
                    Text(String(format: String(localized: "%lld credit(s)"), cost))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.crispCobalt)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.crispCobalt.opacity(0.1), in: Capsule())
                }
            }
        }
        .crispCard()
    }

    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if mode == .translate {
                HStack {
                    Text("Translate into")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.crispInk)
                    Spacer()
                    Picker(selection: $targetLanguage) {
                        ForEach(languages, id: \.self) { language in
                            Text(LocalizedStringKey(language)).tag(language)
                        }
                    } label: {
                        Text("Target language")
                    }
                    .pickerStyle(.menu)
                    .accessibilityLabel(Text("Target language"))
                }
            }
            Button {
                run()
            } label: {
                HStack(spacing: 8) {
                    if isLoading { ProgressView().tint(.white) }
                    Text(mode == .translate ? String(localized: "Translate page") : String(localized: "Review contract"))
                }
            }
            .buttonStyle(CrispPrimaryButtonStyle())
            .disabled(isLoading)
            .accessibilityLabel(Text(mode == .translate ? "Translate page" : "Review contract"))
            Text(mode == .contract ? String(localized: "Not legal advice. Cloud AI reviews only the text on this document.") : String(localized: "The translation is generated from the recognized text and page image. Check names and numbers before official use."))
                .font(.caption2)
                .foregroundStyle(Color.crispInkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .crispCard()
    }

    private func resultCard(_ answer: AIAnswer) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(answer.engine.shortLabel, systemImage: answer.engine == .byo ? "key.fill" : "cloud.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispCobalt)
                Spacer()
                if answer.creditsSpent > 0 {
                    Text(String(format: String(localized: "Credits used: %lld"), answer.creditsSpent))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(Color.crispInkSecondary)
                }
            }
            Text(answer.text)
                .font(.body)
                .foregroundStyle(Color.crispInk)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = answer.text
                    withAnimation { showCopyNotice = true }
                    Task {
                        try? await Task.sleep(nanoseconds: 1_800_000_000)
                        await MainActor.run { withAnimation { showCopyNotice = false } }
                    }
                } label: {
                    Label(String(localized: "Copy result"), systemImage: "doc.on.doc")
                }
                .buttonStyle(CrispSecondaryButtonStyle())
                .accessibilityLabel(Text("Copy result"))
                Spacer()
            }
        }
        .crispCard()
    }

    private func run() {
        errorMessage = nil
        needsUpgrade = false
        answer = nil
        isLoading = true
        let scope = scopeDocument
        let language = targetLanguage
        Task {
            var base64: String?
            if let first = pages.first {
                let url = VaultPaths.fileURL(docID: document.id, name: first.cleanFileName)
                if let data = try? Data(contentsOf: url), let cg = ImageCodec.cgImage(from: data) {
                    base64 = ImageCodec.jpegBase64(cg, maxDimension: 1536, quality: 0.8)
                }
            }
            do {
                let result: AIAnswer
                if mode == .translate {
                    result = try await AIService.shared.translate(document: scope, targetLanguage: language, imageBase64: base64)
                } else {
                    result = try await AIService.shared.contractCheck(document: scope, imageBase64: base64)
                }
                await MainActor.run {
                    isLoading = false
                    answer = result
                    purchaseManager.refreshCredits()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    let message = (error as? LocalizedError)?.errorDescription ?? String(localized: "The AI service is busy. Please try again.")
                    errorMessage = message
                    let hints = ["credits", "Pro feature", "API key", "Restore", "subscribe"]
                    needsUpgrade = hints.contains { message.localizedCaseInsensitiveContains($0) }
                }
            }
        }
    }
}
