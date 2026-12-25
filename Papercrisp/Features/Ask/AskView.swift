import SwiftUI
import SwiftData

struct AskView: View {
    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @EnvironmentObject private var router: AppRouter
    @Query(sort: \Document.updatedAt, order: .reverse) private var allDocuments: [Document]
    @StateObject private var viewModel = AskViewModel()
    @State private var showScopePicker = false
    @State private var showPaywall = false
    @State private var showCitationDetail = false
    @State private var citationDocument: Document?
    @State private var citationPageIndex: Int = 0

    private var activeDocuments: [Document] {
        allDocuments.filter { $0.deletedAt == nil }
    }

    private var scopedDocumentCount: Int {
        if viewModel.selectedDocumentIDs.isEmpty { return activeDocuments.count }
        return activeDocuments.filter { viewModel.selectedDocumentIDs.contains($0.id) }.count
    }

    private var scopeTitle: String {
        if viewModel.selectedDocumentIDs.isEmpty {
            return String(format: String(localized: "All documents (%lld)"), activeDocuments.count)
        }
        return String(format: String(localized: "%lld documents selected"), scopedDocumentCount)
    }

    private var deepCost: Int {
        CreditCost.cost(for: "ask", scopeCount: max(1, scopedDocumentCount))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pageBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    scopeBar
                    if activeDocuments.isEmpty {
                        ScrollView {
                            EmptyStateView(
                                icon: "text.bubble.fill",
                                title: String(localized: "Ask your scans"),
                                message: String(localized: "Scan a page or import a document, then ask anything about it. Answers include page citations."),
                                primaryTitle: nil,
                                primaryAction: nil
                            )
                            .padding(20)
                            .frame(maxWidth: 620)
                            .frame(maxWidth: .infinity)
                        }
                    } else if viewModel.messages.isEmpty {
                        emptyChat
                    } else {
                        chatList
                    }
                    inputArea
                }
            }
            .navigationTitle(Text("Ask"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if !viewModel.messages.isEmpty {
                        Button {
                            viewModel.clear(store: store)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .accessibilityLabel(Text("Clear chat"))
                    }
                }
            }
            .sheet(isPresented: $showScopePicker) {
                DocumentScopePickerView(documents: activeDocuments, selectedIDs: $viewModel.selectedDocumentIDs)
                    .environmentObject(store)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(contextTitle: String(localized: "Unlock deeper answers"), contextSubtitle: String(localized: "Pro adds 60 AI credits every month. Lifetime adds BYO API keys; credit packs never expire."))
                    .environmentObject(purchaseManager)
            }
            .navigationDestination(isPresented: $showCitationDetail) {
                if let citationDocument {
                    DocumentDetailView(document: citationDocument, initialPageIndex: citationPageIndex)
                        .environmentObject(store)
                        .environmentObject(purchaseManager)
                }
            }
            .task {
                viewModel.load(store: store)
                applyPendingScope()
            }
            .onChange(of: router.pendingAskDocumentID) { _, _ in
                applyPendingScope()
            }
            .onReceive(NotificationCenter.default.publisher(for: .papercrispProvenanceNeeded)) { _ in
                viewModel.load(store: store)
            }
        }
    }

    private var scopeBar: some View {
        Button {
            showScopePicker = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "doc.on.doc")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispCobalt)
                Text(scopeTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .lineLimit(1)
                Spacer()
                Text(viewModel.selectedDocumentIDs.isEmpty ? String(localized: "Change") : String(localized: "All"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispCobalt)
                    .onTapGesture {
                        if !viewModel.selectedDocumentIDs.isEmpty {
                            viewModel.selectedDocumentIDs.removeAll()
                        } else {
                            showScopePicker = true
                        }
                    }
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.crispInkSecondary)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 42)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .accessibilityLabel(Text("Ask scope: \(scopeTitle)"))
    }

    private var emptyChat: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Color.crispCobalt.opacity(0.12)).frame(width: 62, height: 62)
                        Image(systemName: "sparkles")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(Color.crispCobalt)
                    }
                    Text("Ask anything about your scans")
                        .font(.title3.bold())
                        .foregroundStyle(Color.crispInk)
                        .multilineTextAlignment(.center)
                    Text("Answers cite the document and page. On-device answers are free. Turn on Deep AI when you need more reasoning.")
                        .font(.subheadline)
                        .foregroundStyle(Color.crispInkSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 18)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(suggestedQuestions, id: \.self) { question in
                        Button {
                            Task { await viewModel.askSuggested(question, store: store, allDocuments: allDocuments, purchase: purchaseManager) }
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "sparkle")
                                    .font(.caption)
                                    .foregroundStyle(Color.crispCobalt)
                                Text(question)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.crispInk)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color.crispInkSecondary)
                            }
                            .padding(14)
                            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Ask: \(question)"))
                    }
                }
                .frame(maxWidth: 560)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var suggestedQuestions: [String] {
        var questions: [String] = []
        if let first = activeDocuments.first {
            questions.append(String(format: String(localized: "Summarize %@"), first.title))
        }
        if activeDocuments.contains(where: { $0.folder == .receipts }) {
            questions.append(String(localized: "How much did I spend on receipts?"))
        }
        if let contract = activeDocuments.first(where: { $0.folder == .contracts || $0.folder == .legal }) {
            questions.append(String(format: String(localized: "What are the key terms in %@?"), contract.title))
        }
        if questions.count < 3 {
            questions.append(String(localized: "What dates appear in my documents?"))
        }
        return Array(questions.prefix(3))
    }

    private var chatList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(viewModel.messages, id: \.id) { message in
                        messageBubble(message)
                            .id(message.id)
                    }
                    if viewModel.isAsking {
                        HStack(spacing: 10) {
                            ProgressView().controlSize(.small)
                            Text("Thinking…")
                                .font(.subheadline)
                                .foregroundStyle(Color.crispInkSecondary)
                            Spacer()
                        }
                        .padding(14)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
                        .id("thinking")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.messages.count) { _, _ in
                withAnimation(.easeOut(duration: 0.25)) {
                    proxy.scrollTo(viewModel.messages.last?.id, anchor: .bottom)
                }
            }
            .onChange(of: viewModel.isAsking) { _, asking in
                if asking {
                    withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo("thinking", anchor: .bottom) }
                }
            }
        }
    }

    private func messageBubble(_ message: ChatMessage) -> some View {
        VStack(alignment: message.role == "user" ? .trailing : .leading, spacing: 6) {
            HStack {
                if message.role == "user" { Spacer(minLength: 40) }
                Text(message.content)
                    .font(.body)
                    .foregroundStyle(message.role == "user" ? Color.white : Color.crispInk)
                    .textSelection(.enabled)
                    .padding(14)
                    .background(
                        message.role == "user" ? Color.crispCobalt : Theme.surface,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(message.role == "user" ? Color.clear : Color.crispHairline, lineWidth: 1)
                    )
                if message.role == "user" { } else { Spacer(minLength: 28) }
            }
            if message.role == "assistant" {
                HStack(spacing: 8) {
                    Label(message.engine.shortLabel, systemImage: message.engine == .glm ? "cloud.fill" : (message.engine == .byo ? "key.fill" : "lock.shield.fill"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.crispInkSecondary)
                    if !message.citations.isEmpty {
                        ForEach(message.citations, id: \.self) { citation in
                            citationChip(citation)
                        }
                    }
                }
                .padding(.leading, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.role == "user" ? .trailing : .leading)
    }

    @ViewBuilder
    private func citationChip(_ citation: String) -> some View {
        let parts = citation.split(separator: "#", maxSplits: 1).map(String.init)
        if parts.count == 2, let docID = UUID(uuidString: parts[0]), let pageNumber = Int(parts[1]), let document = activeDocuments.first(where: { $0.id == docID }) {
            Button {
                citationDocument = document
                citationPageIndex = max(0, pageNumber - 1)
                showCitationDetail = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "doc.text")
                    Text(String(format: String(localized: "%@ p.%lld"), String(document.title.prefix(18)), pageNumber))
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.crispCobalt)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.crispCobalt.opacity(0.1), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(String(format: String(localized: "Open %@ page %lld"), document.title, pageNumber)))
        }
    }

    private var inputArea: some View {
        VStack(spacing: 8) {
            if let error = viewModel.errorMessage {
                VStack(spacing: 8) {
                    CrispBanner(text: error, style: .error)
                    if viewModel.needsUpgrade {
                        HStack(spacing: 10) {
                            Button {
                                showPaywall = true
                            } label: {
                                Text("Get Pro or credits")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 34)
                                    .background(Color.crispCobalt, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            Text("Or add your own API key in Settings → AI Providers.")
                                .font(.caption2)
                                .foregroundStyle(Color.crispInkSecondary)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            HStack(spacing: 10) {
                HStack(spacing: 8) {
                    Button {
                        viewModel.deepAI.toggle()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "bolt.fill")
                                .font(.caption2)
                            Text("Deep AI")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(viewModel.deepAI ? Color.white : Color.crispCobalt)
                        .padding(.horizontal, 10)
                        .frame(height: 34)
                        .background(viewModel.deepAI ? Color.crispCobalt : Color.crispCobalt.opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Deep AI"))
                    .accessibilityValue(Text(viewModel.deepAI ? "On" : "Off"))
                    TextField("Ask about your documents", text: $viewModel.input, axis: .vertical)
                        .lineLimit(1...4)
                        .textInputAutocapitalization(.sentences)
                        .submitLabel(.send)
                        .focused($inputFocused)
                        .onSubmit { sendCurrent() }
                        .accessibilityLabel(Text("Question"))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
                Button {
                    sendCurrent()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(viewModel.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isAsking ? Color.crispInkSecondary.opacity(0.4) : Color.crispCobalt)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isAsking)
                .accessibilityLabel(Text("Send question"))
            }
            .padding(.horizontal, 14)
            Text(deepHint)
                .font(.caption2)
                .foregroundStyle(Color.crispInkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
        }
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.crispHairline).frame(height: 1)
        }
    }

    @FocusState private var inputFocused: Bool

    private var deepHint: String {
        if viewModel.deepAI {
            if purchaseManager.isPro && BYOConfigStore.hasUsableConfiguration && BYOConfigStore.alwaysUseMyKey {
                return String(format: String(localized: "Using %@ · no credits used"), AIService.shared.cloudPathDescription())
            }
            return String(format: String(localized: "Using %@ · %lld credit(s) per question"), AIService.shared.cloudPathDescription(), deepCost)
        }
        return String(localized: "On-device answers are free. Deep AI adds cloud reasoning.")
    }

    private func sendCurrent() {
        inputFocused = false
        Task { await viewModel.send(store: store, allDocuments: allDocuments, purchase: purchaseManager) }
    }

    private func applyPendingScope() {
        guard let id = router.pendingAskDocumentID else { return }
        viewModel.selectedDocumentIDs = [id]
        router.pendingAskDocumentID = nil
    }
}

struct DocumentScopePickerView: View {
    let documents: [Document]
    @Binding var selectedIDs: Set<UUID>
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        selectedIDs.removeAll()
                    } label: {
                        HStack {
                            Text("All documents")
                                .foregroundStyle(Color.crispInk)
                            Spacer()
                            if selectedIDs.isEmpty {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.crispCobalt)
                            }
                        }
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                } footer: {
                    Text("Choose specific documents, or leave all selected to ask across your whole library.")
                }
                Section {
                    ForEach(documents, id: \.id) { document in
                        Button {
                            if selectedIDs.contains(document.id) {
                                selectedIDs.remove(document.id)
                            } else {
                                selectedIDs.insert(document.id)
                            }
                        } label: {
                            HStack(spacing: 12) {
                                AsyncThumbnail(docID: document.id, fileName: document.coverFileName, maxDimension: 160, cornerRadius: 8)
                                    .frame(width: 38, height: 48)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(document.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.crispInk)
                                        .lineLimit(2)
                                    Text("\(document.folder.displayName) · \(document.pageCount) pages")
                                        .font(.caption)
                                        .foregroundStyle(Color.crispInkSecondary)
                                }
                                Spacer()
                                Image(systemName: selectedIDs.contains(document.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedIDs.contains(document.id) ? Color.crispCobalt : Color.crispInkSecondary)
                            }
                            .frame(minHeight: 52)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("\(document.title), \(selectedIDs.contains(document.id) ? "selected" : "not selected")"))
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.pageBackground.ignoresSafeArea())
            .navigationTitle(Text("Ask about"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
