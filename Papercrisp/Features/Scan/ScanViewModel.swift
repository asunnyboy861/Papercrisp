import Foundation
import UIKit
import SwiftUI

struct PresentedDocument: Identifiable, Equatable {
    let id: UUID
}

@MainActor
final class ScanViewModel: ObservableObject {
    @Published var mode: ScanMode = .docs
    @Published var draftID: UUID?
    @Published var draftTitle: String = ""
    @Published var draftFolder: FolderKind = .inbox
    @Published var draftCoverFileName: String = ""
    @Published var draftPageCount: Int = 0
    @Published var isProcessing: Bool = false
    @Published var processingCount: Int = 0
    @Published var presentedDetail: PresentedDocument?
    @Published var presentedReceipt: PresentedDocument?
    @Published var shareItem: ShareItem?
    @Published var errorMessage: String?

    private var draftMode: ScanMode = .docs
    private var queue: [(image: UIImage, mode: ScanMode)] = []
    private var processingTask: Task<Void, Never>?
    private var resetOnDismiss = false

    func setMode(_ newMode: ScanMode) {
        guard newMode != mode else { return }
        mode = newMode
        clearDraft()
        resetOnDismiss = false
    }

    func clearDraft() {
        draftID = nil
        draftTitle = ""
        draftFolder = .inbox
        draftCoverFileName = ""
        draftPageCount = 0
    }

    func handleCaptured(_ image: UIImage) {
        queue.append((image, mode))
        ensureProcessing()
    }

    private func ensureProcessing() {
        guard processingTask == nil else {
            processingCount = queue.count + (isProcessing ? 1 : 0)
            return
        }
        isProcessing = true
        processingCount = queue.count
        processingTask = Task { [weak self] in
            await self?.runQueue()
        }
    }

    private func runQueue() async {
        while !queue.isEmpty {
            let item = queue.removeFirst()
            processingCount = queue.count + 1
            await process(image: item.image, mode: item.mode)
            processingCount = queue.count
        }
        isProcessing = false
        processingCount = 0
        processingTask = nil
    }

    private func process(image: UIImage, mode capturedMode: ScanMode) async {
        let store = DocumentStoreProvider.shared
        let settings = AppSettings.shared
        guard let store else {
            errorMessage = String(localized: "Something went wrong. Please try again.")
            return
        }
        if settings.continuousScan, let draftID, let document = store.document(id: draftID), document.deletedAt == nil {
            _ = await store.appendPage(to: document, image: image, hint: capturedMode.folderHint)
            draftMode = capturedMode
            refreshDraft(document)
        } else {
            let document = await store.createDocument(from: [image], source: .camera, hint: capturedMode.folderHint)
            if let document {
                draftID = document.id
                draftMode = capturedMode
                resetOnDismiss = false
                refreshDraft(document)
            } else {
                errorMessage = String(localized: "Couldn't process that page. Please try again.")
            }
        }
    }

    func importImages(_ images: [UIImage], source: SourceKind = .photo) async {
        guard !images.isEmpty, let store = DocumentStoreProvider.shared else { return }
        isProcessing = true
        defer { isProcessing = false }
        let document = await store.createDocument(from: images, source: source, hint: mode.folderHint)
        guard let document else {
            errorMessage = String(localized: "Couldn't import those pages. Please try again.")
            return
        }
        draftID = document.id
        draftMode = mode
        refreshDraft(document)
        resetOnDismiss = true
        presentedDetail = PresentedDocument(id: document.id)
    }

    func importPDF(url: URL) async {
        let images = await Task.detached(priority: .userInitiated) { PDFPageRenderer.render(url: url) }.value
        guard !images.isEmpty else {
            errorMessage = String(localized: "Couldn't open that PDF. Try another file.")
            return
        }
        await importImages(images, source: .pdfImport)
    }

    private func refreshDraft(_ document: Document) {
        draftID = document.id
        draftTitle = document.title
        draftFolder = document.folder
        draftCoverFileName = document.coverFileName
        draftPageCount = document.pageCount
    }

    func finishDraft() {
        guard let draftID, let store = DocumentStoreProvider.shared, store.document(id: draftID) != nil else { return }
        resetOnDismiss = true
        if draftMode == .receipts && draftPageCount > 0 {
            presentedReceipt = PresentedDocument(id: draftID)
        } else {
            presentedDetail = PresentedDocument(id: draftID)
        }
    }

    func openDraft() {
        guard let draftID else { return }
        resetOnDismiss = false
        presentedDetail = PresentedDocument(id: draftID)
    }

    func shareDraftPDF() {
        guard let draftID, let store = DocumentStoreProvider.shared, let document = store.document(id: draftID) else { return }
        Task {
            do {
                let url = try await store.exportPDF(for: document, quality: .high, paper: .a4)
                shareItem = ShareItem(url: url)
            } catch {
                errorMessage = String(localized: "Couldn't export that PDF. Please try again.")
            }
        }
    }

    func handleDetailDismiss() {
        presentedDetail = nil
        if resetOnDismiss {
            clearDraft()
            resetOnDismiss = false
        }
    }

    func handleReceiptDismiss() {
        presentedReceipt = nil
        if resetOnDismiss {
            clearDraft()
            resetOnDismiss = false
        }
    }
}

@MainActor
enum DocumentStoreProvider {
    static var shared: DocumentStore?
}
