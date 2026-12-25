import SwiftUI
import UIKit

struct DocumentDetailView: View {
    let document: Document
    var initialPageIndex: Int = 0
    var isModal: Bool = false

    @EnvironmentObject private var store: DocumentStore
    @EnvironmentObject private var purchaseManager: PurchaseManager
    @EnvironmentObject private var router: AppRouter
    @Environment(\.dismiss) private var dismiss

    @State private var pages: [Page] = []
    @State private var selectedPageIndex: Int
    @State private var cleanImage: UIImage?
    @State private var rawImage: UIImage?
    @State private var shareItem: ShareItem?

    @State private var showRename = false
    @State private var renameText = ""
    @State private var showTagEditor = false
    @State private var showIDCopy = false
    @State private var showReceipts = false
    @State private var showOrganizer = false
    @State private var showDeleteConfirm = false
    @State private var showExportTextOptions = false
    @State private var erasePage: Page?
    @State private var aiMode: DetailAIMode?

    @State private var isWorking = false
    @State private var workingText = ""
    @State private var toastText: String?
    @State private var toastStyle: CrispBanner.Style = .success
    @State private var toastTask: Task<Void, Never>?

    init(document: Document, initialPageIndex: Int = 0, isModal: Bool = false) {
        self.document = document
        self.initialPageIndex = initialPageIndex
        self.isModal = isModal
        _selectedPageIndex = State(initialValue: max(0, initialPageIndex))
    }

    private var currentPage: Page? {
        pages.indices.contains(selectedPageIndex) ? pages[selectedPageIndex] : nil
    }

    var body: some View {
        ZStack {
            Theme.pageBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    previewSection
                    if pages.count > 1 {
                        pageStrip
                    }
                    quickActions
                    titleCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 30)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            if isWorking || store.isBusy {
                LoadingOverlay(text: workingText.isEmpty ? (store.busyStatus.isEmpty ? String(localized: "Working…") : store.busyStatus) : workingText)
            }
            if let toastText {
                VStack {
                    CrispBanner(text: toastText, style: toastStyle)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    Spacer()
                }
            }
        }
        .navigationTitle(Text(document.title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isModal {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .accessibilityLabel(Text("Close"))
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                moreMenu
            }
        }
        .task(id: "\(document.id.uuidString)-\(store.revision)-\(selectedPageIndex)") {
            await refresh()
        }
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
        .sheet(isPresented: $showTagEditor) {
            TagEditorView(document: document)
                .environmentObject(store)
        }
        .sheet(isPresented: $showIDCopy) {
            IDCopyView(document: document)
                .environmentObject(store)
        }
        .sheet(item: $aiMode) { mode in
            AIDetailSheetView(document: document, pages: pages, mode: mode)
                .environmentObject(purchaseManager)
        }
        .navigationDestination(isPresented: $showReceipts) {
            ReceiptReviewView(document: document, isModal: false)
                .environmentObject(store)
                .environmentObject(purchaseManager)
        }
        .navigationDestination(isPresented: $showOrganizer) {
            PageOrganizerView(document: document)
                .environmentObject(store)
        }
        .navigationDestination(isPresented: eraseBinding) {
            if let erasePage {
                EraseView(document: document, page: erasePage)
                    .environmentObject(store)
                    .environmentObject(purchaseManager)
            }
        }
        .alert(Text("Rename document"), isPresented: $showRename) {
            TextField("Document title", text: $renameText)
            Button("Save") {
                store.rename(document, title: renameText)
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("AI will not overwrite a title you set yourself.")
        }
        .confirmationDialog(Text("Export text"), isPresented: $showExportTextOptions, titleVisibility: .visible) {
            Button("Markdown (.md)") { exportText(.markdown) }
            Button("Plain text (.txt)") { exportText(.plain) }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(Text("Delete this document?"), isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                store.softDelete(document)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It will stay in Recently Deleted for 30 days.")
        }
    }

    private var eraseBinding: Binding<Bool> {
        Binding(get: { erasePage != nil }, set: { if !$0 { erasePage = nil } })
    }

    private var previewSection: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
            if let cleanImage {
                BeforeAfterSlider(before: rawImage, after: cleanImage, showLabels: rawImage != nil)
                    .aspectRatio(max(0.52, cleanImage.size.width / max(1, cleanImage.size.height)), contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            } else {
                VStack(spacing: 10) {
                    ProgressView().tint(Color.crispCobalt)
                    Text("Loading page…")
                        .font(.subheadline)
                        .foregroundStyle(Color.crispInkSecondary)
                }
                .frame(maxWidth: .infinity, minHeight: 300)
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        .overlay(alignment: .topTrailing) {
            if let page = currentPage {
                Text(page.preset.displayName)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(10)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var pageStrip: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                        Button {
                            selectedPageIndex = index
                        } label: {
                            AsyncThumbnail(docID: document.id, fileName: page.cleanFileName, maxDimension: 200, cornerRadius: 10)
                                .frame(width: 52, height: 68)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(selectedPageIndex == index ? Color.crispCobalt : Color.crispHairline, lineWidth: selectedPageIndex == index ? 3 : 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(String(format: String(localized: "Page %lld"), index + 1)))
                        .accessibilityAddTraits(selectedPageIndex == index ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
            HStack {
                Text(String(format: String(localized: "Page %lld of %lld"), min(selectedPageIndex + 1, max(1, pages.count)), pages.count))
                    .font(.caption)
                    .foregroundStyle(Color.crispInkSecondary)
                Spacer()
                Button {
                    showOrganizer = true
                } label: {
                    Label(String(localized: "Organize pages"), systemImage: "square.grid.2x2")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.crispCobalt)
                        .frame(minHeight: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Organize pages"))
            }
        }
    }

    private var titleCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                Button {
                    renameText = document.title
                    showRename = true
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(document.title.isEmpty ? String(localized: "Untitled scan") : document.title)
                            .font(.title3.bold())
                            .foregroundStyle(Color.crispInk)
                            .multilineTextAlignment(.leading)
                        Image(systemName: "pencil")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.crispCobalt)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(format: String(localized: "Rename %@"), document.title)))
                Spacer(minLength: 0)
                Button {
                    store.toggleFavorite(document)
                } label: {
                    Image(systemName: document.isFavorite ? "star.fill" : "star")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(document.isFavorite ? Color.crispSignal : Color.crispInkSecondary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(document.isFavorite ? "Remove from favorites" : "Add to favorites"))
            }
            if !document.summary.isEmpty {
                Text(document.summary)
                    .font(.subheadline)
                    .foregroundStyle(Color.crispInkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Menu {
                        ForEach(FolderKind.allCases) { folder in
                            Button {
                                store.move(document, to: folder)
                            } label: {
                                Label(folder.displayName, systemImage: folder.systemImage)
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: document.folder.systemImage)
                                .font(.caption)
                            Text(document.folder.displayName)
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .crispChip()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(String(format: String(localized: "Filed under %@"), document.folder.displayName)))
                    Button {
                        showTagEditor = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "tag")
                                .font(.caption)
                            Text(document.tags.isEmpty ? String(localized: "Add tags") : document.tags.joined(separator: ", "))
                                .lineLimit(1)
                            Image(systemName: "pencil")
                                .font(.caption2)
                        }
                        .crispChip()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Edit tags"))
                }
            }
        }
        .crispCard()
    }

    private var quickActions: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                DetailQuickButton(title: String(localized: "PDF"), systemImage: "doc.richtext") {
                    sharePDF()
                }
                .accessibilityIdentifier("detail_pdf_button")
                DetailQuickButton(title: String(localized: "Copy text"), systemImage: "doc.on.doc") {
                    copyText()
                }
                .accessibilityIdentifier("detail_copy_text_button")
                DetailQuickButton(title: String(localized: "Print"), systemImage: "printer") {
                    printDocument()
                }
                DetailQuickButton(title: String(localized: "Erase handwriting"), systemImage: "eraser.fill") {
                    if let page = currentPage { erasePage = page }
                }
                .accessibilityIdentifier("detail_erase_button")
                DetailQuickButton(title: String(localized: "Ask"), systemImage: "sparkles") {
                    router.openAsk(for: document)
                    if isModal { dismiss() }
                }
                DetailQuickButton(title: String(localized: "Receipts"), systemImage: "tablecells") {
                    showReceipts = true
                }
                .accessibilityIdentifier("detail_receipts_button")
                DetailQuickButton(title: String(localized: "Translate"), systemImage: "character.book.closed.fill") {
                    aiMode = .translate
                }
                DetailQuickButton(title: String(localized: "Contract check"), systemImage: "doc.text.magnifyingglass") {
                    aiMode = .contract
                }
                DetailQuickButton(title: String(localized: "ID copy"), systemImage: "person.text.rectangle") {
                    showIDCopy = true
                }
                DetailQuickButton(title: String(localized: "Organize pages"), systemImage: "square.grid.2x2") {
                    showOrganizer = true
                }
                DetailQuickButton(title: String(localized: "Export text"), systemImage: "arrow.up.doc") {
                    showExportTextOptions = true
                }
                DetailQuickButton(title: String(localized: "Share PDF"), systemImage: "square.and.arrow.up") {
                    sharePDF()
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
        .padding(.horizontal, -2)
    }

    private var moreMenu: some View {
        Menu {
            Button {
                renameText = document.title
                showRename = true
            } label: {
                Label(String(localized: "Rename"), systemImage: "pencil")
            }
            Button {
                showTagEditor = true
            } label: {
                Label(String(localized: "Edit tags"), systemImage: "tag")
            }
            Menu {
                ForEach(FolderKind.allCases) { folder in
                    Button {
                        store.move(document, to: folder)
                    } label: {
                        Label(folder.displayName, systemImage: folder.systemImage)
                    }
                }
            } label: {
                Label(String(localized: "Move to folder"), systemImage: "folder")
            }
            Button {
                rerunOCR()
            } label: {
                Label(String(localized: "Re-run OCR"), systemImage: "text.viewfinder")
            }
            Menu {
                ForEach(PresetKind.allCases) { preset in
                    Button(preset.displayName) {
                        applyPreset(preset)
                    }
                }
            } label: {
                Label(String(localized: "Change page preset"), systemImage: "camera.filters")
            }
            Divider()
            Button {
                showOrganizer = true
            } label: {
                Label(String(localized: "Organize pages"), systemImage: "square.grid.2x2")
            }
            Button {
                showExportTextOptions = true
            } label: {
                Label(String(localized: "Export text"), systemImage: "arrow.up.doc")
            }
            Button {
                sharePDF()
            } label: {
                Label(String(localized: "Share PDF"), systemImage: "square.and.arrow.up")
            }
            Divider()
            Button(role: .destructive) {
                showDeleteConfirm = true
            } label: {
                Label(String(localized: "Delete document"), systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.system(size: 18, weight: .semibold))
        }
        .accessibilityLabel(Text("More actions"))
    }

    private func refresh() async {
        let updated = store.pages(for: document)
        pages = updated
        if selectedPageIndex >= updated.count {
            selectedPageIndex = max(0, updated.count - 1)
        }
        guard let page = currentPage else {
            cleanImage = nil
            rawImage = nil
            return
        }
        let cleanURL = VaultPaths.fileURL(docID: document.id, name: page.cleanFileName)
        let rawURL = VaultPaths.fileURL(docID: document.id, name: page.rawFileName)
        let cleanData = await Task.detached(priority: .userInitiated) { try? Data(contentsOf: cleanURL) }.value
        let rawData = await Task.detached(priority: .userInitiated) { try? Data(contentsOf: rawURL) }.value
        cleanImage = cleanData.flatMap { UIImage(data: $0) }
        rawImage = rawData.flatMap { UIImage(data: $0) }
    }

    private func copyText() {
        let text = document.ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            showToast(String(localized: "No text found yet. Try Re-run OCR."), style: .error)
            return
        }
        UIPasteboard.general.string = text
        showToast(String(localized: "Text copied."), style: .success)
    }

    private func sharePDF() {
        isWorking = true
        workingText = String(localized: "Preparing PDF…")
        Task {
            do {
                let url = try await store.exportPDF(for: document, quality: .high, paper: .a4)
                isWorking = false
                shareItem = ShareItem(url: url)
            } catch {
                isWorking = false
                showToast(String(localized: "Couldn't export that PDF. Please try again."), style: .error)
            }
        }
    }

    private func printDocument() {
        isWorking = true
        workingText = String(localized: "Preparing print…")
        Task {
            do {
                let url = try await store.exportPDF(for: document, quality: .high, paper: .a4)
                let data = try Data(contentsOf: url)
                isWorking = false
                PrintHelper.printPDF(data, jobName: document.title)
            } catch {
                isWorking = false
                showToast(String(localized: "Couldn't prepare that print. Please try again."), style: .error)
            }
        }
    }

    private func exportText(_ format: DocumentStore.TextExportFormat) {
        isWorking = true
        workingText = String(localized: "Preparing text…")
        Task {
            do {
                let url = try await store.exportText(for: document, format: format)
                isWorking = false
                shareItem = ShareItem(url: url)
            } catch {
                isWorking = false
                showToast(String(localized: "No text found yet. Try Re-run OCR."), style: .error)
            }
        }
    }

    private func applyPreset(_ preset: PresetKind) {
        guard let page = currentPage else { return }
        isWorking = true
        workingText = String(localized: "Enhancing page…")
        Task {
            await store.reprocessPage(page, document: document, preset: preset)
            isWorking = false
            showToast(String(localized: "Preset applied."), style: .success)
        }
    }

    private func rerunOCR() {
        isWorking = true
        workingText = String(localized: "Reading text…")
        Task {
            await store.reRunOCR(for: document)
            isWorking = false
            showToast(String(localized: "Text refreshed."), style: .success)
        }
    }

    private func showToast(_ message: String, style: CrispBanner.Style) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            toastText = message
            toastStyle = style
        }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.2)) {
                    if toastText == message { toastText = nil }
                }
            }
        }
    }
}

struct DetailQuickButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.crispCobalt)
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 82)
            .frame(minHeight: 84)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
    }
}

struct DetailToolTile: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.crispCobalt)
                    .frame(width: 40, height: 40)
                    .background(Color.crispCobalt.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.crispInk)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 94)
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.crispHairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
    }
}

struct TagEditorView: View {
    let document: Document
    @EnvironmentObject private var store: DocumentStore
    @Environment(\.dismiss) private var dismiss
    @State private var tagsText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Tags (comma separated)", text: $tagsText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityLabel(Text("Tags"))
                } footer: {
                    Text("Use short lowercase words like cvs, 2026, warranty. Tags help you search your library.")
                }
            }
            .navigationTitle(Text("Edit tags"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let tags = tagsText.split(separator: ",").map { String($0) }
                        store.updateTags(document, tags: tags)
                        dismiss()
                    }
                }
            }
            .onAppear {
                tagsText = document.tags.joined(separator: ", ")
            }
        }
    }
}
