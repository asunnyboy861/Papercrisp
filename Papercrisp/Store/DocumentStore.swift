import Foundation
import SwiftData
import UIKit
import SwiftUI

struct MetaSnapshot: Codable, Sendable {
    let id: UUID
    let title: String
    let folder: String
    let tags: [String]
    let source: String
    let pageCount: Int
    let updatedAt: Date
    let engineVersion: String
}

@MainActor
final class DocumentStore: ObservableObject {
    let container: ModelContainer
    private var context: ModelContext { container.mainContext }
    private let engine = CrispEngine()
    private let ocr = CrispOCR()
    private let vault = FileVault.shared

    @Published private(set) var revision = 0
    @Published var duplicateNotice: String?
    @Published var isBusy = false
    @Published var busyStatus = ""

    init(container: ModelContainer) {
        self.container = container
    }

    private func bump() {
        revision += 1
    }

    func allDocuments(includeDeleted: Bool = false) -> [Document] {
        let descriptor = FetchDescriptor<Document>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        let fetched = (try? context.fetch(descriptor)) ?? []
        if includeDeleted { return fetched }
        return fetched.filter { $0.deletedAt == nil }
    }

    func deletedDocuments() -> [Document] {
        allDocuments(includeDeleted: true).filter { $0.deletedAt != nil }.sorted { ($0.deletedAt ?? .distantPast) > ($1.deletedAt ?? .distantPast) }
    }

    func document(id: UUID) -> Document? {
        let descriptor = FetchDescriptor<Document>(predicate: #Predicate { $0.id == id })
        return (try? context.fetch(descriptor))?.first
    }

    func pages(for document: Document) -> [Page] {
        let docID = document.id
        let descriptor = FetchDescriptor<Page>(predicate: #Predicate { $0.documentID == docID })
        let fetched = (try? context.fetch(descriptor)) ?? []
        return fetched.sorted { $0.index < $1.index }
    }

    func provenanceLog(limit: Int = 100) -> [AIProvenance] {
        let descriptor = FetchDescriptor<AIProvenance>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        let all = (try? context.fetch(descriptor)) ?? []
        return Array(all.prefix(limit))
    }

    func cloudUploadCount(days: Int = 30) -> Int {
        let cutoff = Date().addingTimeInterval(-Double(days) * 86400)
        let descriptor = FetchDescriptor<AIProvenance>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        let all = (try? context.fetch(descriptor)) ?? []
        return all.filter { $0.createdAt >= cutoff && ($0.engine == .glm || $0.engine == .byo) }.count
    }

    func clearProvenance() {
        let descriptor = FetchDescriptor<AIProvenance>()
        let all = (try? context.fetch(descriptor)) ?? []
        for item in all { context.delete(item) }
        try? context.save()
        bump()
    }

    func messages(threadID: UUID) -> [ChatMessage] {
        let descriptor = FetchDescriptor<ChatMessage>(sortBy: [SortDescriptor(\.createdAt, order: .forward)])
        let all = (try? context.fetch(descriptor)) ?? []
        return all.filter { $0.threadID == threadID }
    }

    func saveMessage(threadID: UUID, documentIDs: [UUID], role: String, content: String, citations: [String], engine: EngineTag) {
        let message = ChatMessage(threadID: threadID, documentIDs: documentIDs, role: role, content: content, citations: citations, engine: engine)
        context.insert(message)
        try? context.save()
        bump()
    }

    func clearMessages(threadID: UUID) {
        let descriptor = FetchDescriptor<ChatMessage>()
        let all = (try? context.fetch(descriptor)) ?? []
        for item in all where item.threadID == threadID { context.delete(item) }
        try? context.save()
        bump()
    }

    func logProvenance(documentID: UUID, task: String, engine: EngineTag, model: String, tokensIn: Int, tokensOut: Int, creditCost: Int, status: String, note: String = "") {
        let record = AIProvenance(documentID: documentID, task: task, engine: engine, model: model, creditCost: creditCost, status: status, note: note)
        record.tokensIn = tokensIn
        record.tokensOut = tokensOut
        context.insert(record)
        try? context.save()
        bump()
    }

    func createDocument(from images: [UIImage], source: SourceKind, hint: FolderKind? = nil) async -> Document? {
        guard !images.isEmpty else { return nil }
        let document = Document(title: String(localized: "Scanning…"), folder: hint ?? .inbox, source: source)
        context.insert(document)
        let docID = document.id
        var combinedText = ""
        var readyCount = 0
        var firstHash = ""
        for (offset, image) in images.enumerated() {
            let page = Page(documentID: docID, index: offset, rawFileName: "")
            context.insert(page)
            if let result = await processImage(image, page: page, docID: docID, requested: .auto) {
                combinedText += result.text + "\n"
                readyCount += 1
                if offset == 0 {
                    document.coverFileName = page.cleanFileName
                    firstHash = page.dHash + ":" + page.contentHash
                }
            } else {
                context.delete(page)
            }
            bump()
        }
        document.pageCount = readyCount
        document.ocrText = combinedText.trimmingCharacters(in: .whitespacesAndNewlines)
        document.contentHash = firstHash
        document.updatedAt = Date()
        if !combinedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let suggestion = MetadataSuggester.suggest(text: combinedText, pageCount: readyCount, hint: hint)
            if !document.userRenamed {
                document.title = suggestion.title
                document.folder = (hint == .receipts || hint == .ids) ? hint! : suggestion.folder
                document.tags = suggestion.tags
                document.summary = suggestion.summary
            }
        } else if !document.userRenamed {
            document.title = defaultTitle(for: source)
        }
        try? context.save()
        await writeMeta(document: document)
        SpotlightIndexer.index(document: document, text: document.ocrText)
        detectDuplicate(for: document)
        bump()
        return document
    }

    func appendPage(to document: Document, image: UIImage, hint: FolderKind? = nil) async -> Page? {
        let existing = pages(for: document)
        let page = Page(documentID: document.id, index: existing.count, rawFileName: "")
        context.insert(page)
        guard let result = await processImage(image, page: page, docID: document.id, requested: .auto) else {
            context.delete(page)
            bump()
            return nil
        }
        if document.coverFileName.isEmpty {
            document.coverFileName = page.cleanFileName
        }
        document.pageCount = pages(for: document).filter { $0.stage == .ready || $0.stage == .partial }.count
        if !result.text.isEmpty {
            document.ocrText = (document.ocrText + "\n" + result.text).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if !document.userRenamed && existing.isEmpty && !result.text.isEmpty {
            let suggestion = MetadataSuggester.suggest(text: document.ocrText, pageCount: document.pageCount, hint: hint)
            document.title = suggestion.title
            document.folder = hint ?? suggestion.folder
            document.tags = suggestion.tags
            document.summary = suggestion.summary
        }
        document.updatedAt = Date()
        try? context.save()
        await writeMeta(document: document)
        SpotlightIndexer.index(document: document, text: document.ocrText)
        detectDuplicate(for: document)
        bump()
        return page
    }

    private func processImage(_ image: UIImage, page: Page, docID: UUID, requested: PresetKind) async -> (text: String, confidence: Double)? {
        guard let rawCG = ImageCodec.cgImage(from: image), let rawData = ImageCodec.jpegData(rawCG, quality: 0.92) else {
            page.stage = .failed
            page.updatedAt = Date()
            try? context.save()
            return nil
        }
        let rawName = VaultPaths.rawName(page.id)
        do {
            try await vault.write(rawData, docID: docID, name: rawName, overwrite: true)
        } catch {
            page.stage = .failed
            page.updatedAt = Date()
            try? context.save()
            return nil
        }
        page.rawFileName = rawName
        page.stage = .captured
        page.updatedAt = Date()
        try? context.save()
        let output = await engine.process(raw: rawCG, rawData: rawData, requested: requested)
        guard let rectData = ImageCodec.jpegData(output.rectified, quality: 0.9), let cleanData = ImageCodec.jpegData(output.clean, quality: 0.9) else {
            page.stage = .failed
            page.updatedAt = Date()
            try? context.save()
            return nil
        }
        let rectName = VaultPaths.rectName(page.id)
        let cleanName = VaultPaths.cleanName(page.id)
        do {
            try await vault.write(rectData, docID: docID, name: rectName, overwrite: true)
            try await vault.write(cleanData, docID: docID, name: cleanName, overwrite: true)
        } catch {
            page.stage = .failed
            page.updatedAt = Date()
            try? context.save()
            return nil
        }
        page.rectFileName = rectName
        page.cleanFileName = cleanName
        page.width = output.clean.width
        page.height = output.clean.height
        page.presetRaw = requested == .auto ? output.preset.rawValue : requested.rawValue
        page.qualityScore = output.quality
        page.dHash = output.dHash
        page.contentHash = output.contentHash
        page.stage = .cleaned
        page.updatedAt = Date()
        try? context.save()
        var extractedText = ""
        var confidence = 0.0
        do {
            let recognized = try await ocr.recognize(output.clean)
            extractedText = recognized.fullText
            confidence = recognized.averageConfidence
            if let data = try? JSONEncoder().encode(recognized) {
                try? await vault.write(data, docID: docID, name: VaultPaths.ocrName(page.id), overwrite: true)
            }
            page.stage = .ready
        } catch {
            page.stage = .partial
        }
        page.ocrText = extractedText
        page.ocrConfidence = confidence
        page.updatedAt = Date()
        try? context.save()
        return (extractedText, confidence)
    }

    func reprocessPage(_ page: Page, document: Document, preset: PresetKind) async {
        let rawURL = VaultPaths.fileURL(docID: document.id, name: page.rawFileName)
        guard let rawData = try? Data(contentsOf: rawURL), let rawCG = ImageCodec.cgImage(from: rawData) else { return }
        isBusy = true
        busyStatus = String(localized: "Enhancing page…")
        defer { isBusy = false; busyStatus = "" }
        let output = await engine.process(raw: rawCG, rawData: rawData, requested: preset)
        guard let rectData = ImageCodec.jpegData(output.rectified, quality: 0.9), let cleanData = ImageCodec.jpegData(output.clean, quality: 0.9) else { return }
        let rectName = VaultPaths.rectName(page.id)
        let cleanName = VaultPaths.cleanName(page.id)
        _ = try? await vault.write(rectData, docID: document.id, name: rectName, overwrite: true)
        _ = try? await vault.write(cleanData, docID: document.id, name: cleanName, overwrite: true)
        page.rectFileName = rectName
        page.cleanFileName = cleanName
        page.width = output.clean.width
        page.height = output.clean.height
        page.presetRaw = output.preset.rawValue
        page.qualityScore = output.quality
        page.updatedAt = Date()
        if let recognized = try? await ocr.recognize(output.clean) {
            page.ocrText = recognized.fullText
            page.ocrConfidence = recognized.averageConfidence
            page.stage = .ready
            if let data = try? JSONEncoder().encode(recognized) {
                _ = try? await vault.write(data, docID: document.id, name: VaultPaths.ocrName(page.id), overwrite: true)
            }
        } else {
            page.stage = .partial
        }
        if page.id == pages(for: document).first?.id {
            document.coverFileName = cleanName
        }
        refreshAggregates(for: document)
        document.updatedAt = Date()
        try? context.save()
        await ImageCache.shared.removeAll()
        bump()
    }

    func reRunOCR(for document: Document) async {
        isBusy = true
        busyStatus = String(localized: "Reading text…")
        defer { isBusy = false; busyStatus = "" }
        for page in pages(for: document) {
            guard !page.cleanFileName.isEmpty else { continue }
            let url = VaultPaths.fileURL(docID: document.id, name: page.cleanFileName)
            guard let data = try? Data(contentsOf: url), let cg = ImageCodec.cgImage(from: data) else { continue }
            do {
                let recognized = try await ocr.recognize(cg)
                page.ocrText = recognized.fullText
                page.ocrConfidence = recognized.averageConfidence
                page.stage = .ready
                page.updatedAt = Date()
                if let encoded = try? JSONEncoder().encode(recognized) {
                    _ = try? await vault.write(encoded, docID: document.id, name: VaultPaths.ocrName(page.id), overwrite: true)
                }
            } catch {
                if page.stage != .failed { page.stage = .partial }
            }
        }
        refreshAggregates(for: document)
        if !document.userRenamed && !document.ocrText.isEmpty {
            let suggestion = MetadataSuggester.suggest(text: document.ocrText, pageCount: document.pageCount, hint: document.folder == .inbox ? nil : document.folder)
            document.title = suggestion.title
            document.folder = suggestion.folder
            document.tags = suggestion.tags
            document.summary = suggestion.summary
        }
        document.updatedAt = Date()
        try? context.save()
        SpotlightIndexer.index(document: document, text: document.ocrText)
        bump()
    }

    private func refreshAggregates(for document: Document) {
        let all = pages(for: document)
        document.pageCount = all.filter { $0.stage == .ready || $0.stage == .partial }.count
        document.ocrText = all.map(\.ocrText).filter { !$0.isEmpty }.joined(separator: "\n")
        if let first = all.first, document.coverFileName.isEmpty {
            document.coverFileName = first.cleanFileName
        }
    }

    func loadImage(docID: UUID, name: String, maxDimension: CGFloat? = nil) async -> UIImage? {
        await ImageCache.shared.image(docID: docID, name: name, maxDimension: maxDimension)
    }

    func coverImage(for document: Document, maxDimension: CGFloat = 420) async -> UIImage? {
        var name = document.coverFileName
        if name.isEmpty, let first = pages(for: document).first(where: { !$0.cleanFileName.isEmpty }) {
            name = first.cleanFileName
        }
        guard !name.isEmpty else { return nil }
        return await ImageCache.shared.image(docID: document.id, name: name, maxDimension: maxDimension)
    }

    func pageInputs(for document: Document, paper: PaperSize = .a4, quality: PDFQuality = .high) async -> [PDFExporter.PageInput] {
        var inputs: [PDFExporter.PageInput] = []
        for page in pages(for: document) {
            guard !page.cleanFileName.isEmpty else { continue }
            let url = VaultPaths.fileURL(docID: document.id, name: page.cleanFileName)
            guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else { continue }
            var ocrDoc: OCRDocument?
            if let jsonData = try? await vault.read(docID: document.id, name: VaultPaths.ocrName(page.id)),
               let decoded = try? JSONDecoder().decode(OCRDocument.self, from: jsonData) {
                ocrDoc = decoded
            } else if !page.ocrText.isEmpty {
                ocrDoc = OCRDocument(fullText: page.ocrText, paragraphs: [], tables: [], words: [], detectedLanguage: document.language)
            }
            inputs.append(PDFExporter.PageInput(image: image, ocr: ocrDoc))
        }
        return inputs
    }

    func exportPDF(for document: Document, quality: PDFQuality = .high, paper: PaperSize = .a4) async throws -> URL {
        let inputs = await pageInputs(for: document, paper: paper, quality: quality)
        let data = try PDFExporter.makeSearchablePDF(pages: inputs, paper: paper, quality: quality)
        let base = sanitizedFileName(document.title.isEmpty ? "Papercrisp Scan" : document.title)
        let fileName = "\(base).pdf"
        let url = try await vault.writeTempExport(data, fileName: fileName)
        let exportID = UUID()
        _ = try? await vault.write(data, docID: document.id, name: "exports/\(exportID.uuidString).pdf", overwrite: true)
        let record = ExportRecord(documentID: document.id, format: "pdf", fileName: fileName, bytes: data.count)
        context.insert(record)
        try? context.save()
        bump()
        return url
    }

    enum TextExportFormat: String {
        case plain, markdown
        var fileExtension: String { self == .plain ? "txt" : "md" }
        var displayName: String { self == .plain ? String(localized: "Plain text") : String(localized: "Markdown") }
    }

    func exportText(for document: Document, format: TextExportFormat) async throws -> URL {
        let text = document.ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw CocoaError(.fileNoSuchFile) }
        let data = format == .markdown ? OfficeExporter.makeMarkdown(title: document.title, text: text) : Data(text.utf8)
        let base = sanitizedFileName(document.title.isEmpty ? "Papercrisp Scan" : document.title)
        let url = try await vault.writeTempExport(data, fileName: "\(base).\(format.fileExtension)")
        let record = ExportRecord(documentID: document.id, format: format.rawValue, fileName: url.lastPathComponent, bytes: data.count)
        context.insert(record)
        try? context.save()
        bump()
        return url
    }

    func exportReceipts(rows: [ReceiptRow], format: String) async throws -> URL {
        let header = ["Merchant", "Date", "Total", "Tax", "Category", "Page"]
        let body = rows.map { [$0.merchant, $0.date, $0.total, $0.tax, categoryLabel($0.category), "\($0.pageIndex)"] }
        let data: Data
        let ext: String
        if format == "xlsx" {
            data = OfficeExporter.makeXLSX(sheetName: "Receipts", rows: [header] + body, numericColumns: [2, 3])
            ext = "xlsx"
        } else {
            data = OfficeExporter.makeCSV(rows: [header] + body)
            ext = "csv"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        let name = String(format: String(localized: "Papercrisp Receipts %@"), formatter.string(from: Date()))
        let url = try await vault.writeTempExport(data, fileName: "\(name).\(ext)")
        bump()
        return url
    }

    func categoryLabel(_ raw: String) -> String {
        ReceiptCategory(rawValue: raw)?.displayName ?? raw
    }

    func rename(_ document: Document, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        document.title = trimmed
        document.userRenamed = true
        document.updatedAt = Date()
        try? context.save()
        Task { await writeMeta(document: document) }
        SpotlightIndexer.index(document: document, text: document.ocrText)
        bump()
    }

    func move(_ document: Document, to folder: FolderKind) {
        document.folder = folder
        document.updatedAt = Date()
        try? context.save()
        SpotlightIndexer.index(document: document, text: document.ocrText)
        bump()
    }

    func toggleFavorite(_ document: Document) {
        document.isFavorite.toggle()
        document.updatedAt = Date()
        try? context.save()
        bump()
    }

    func updateTags(_ document: Document, tags: [String]) {
        let cleaned = tags.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }.filter { !$0.isEmpty }
        document.tags = Array(NSOrderedSet(array: cleaned)) as? [String] ?? cleaned
        document.updatedAt = Date()
        try? context.save()
        bump()
    }

    func softDelete(_ document: Document) {
        document.deletedAt = Date()
        document.updatedAt = Date()
        try? context.save()
        SpotlightIndexer.remove(documentID: document.id)
        bump()
    }

    func restore(_ document: Document) {
        document.deletedAt = nil
        document.updatedAt = Date()
        try? context.save()
        SpotlightIndexer.index(document: document, text: document.ocrText)
        bump()
    }

    func permanentlyDelete(_ document: Document) async {
        let docID = document.id
        for page in pages(for: document) {
            context.delete(page)
        }
        let fieldDescriptor = FetchDescriptor<ExtractedField>(predicate: #Predicate { $0.documentID == docID })
        for field in (try? context.fetch(fieldDescriptor)) ?? [] { context.delete(field) }
        context.delete(document)
        try? context.save()
        await vault.deleteDocument(docID)
        SpotlightIndexer.remove(documentID: docID)
        bump()
    }

    func cleanupDeleted() async {
        let cutoff = Date().addingTimeInterval(-30 * 86400)
        let expired = deletedDocuments().filter { ($0.deletedAt ?? Date()) < cutoff }
        for document in expired {
            await permanentlyDelete(document)
        }
    }

    func merge(_ documents: [Document]) async -> Document? {
        let valid = documents.filter { $0.deletedAt == nil }
        guard valid.count >= 2 else { return nil }
        isBusy = true
        busyStatus = String(localized: "Merging documents…")
        defer { isBusy = false; busyStatus = "" }
        let merged = Document(title: String(format: String(localized: "Merged: %@"), valid[0].title), folder: valid[0].folder, source: .merged)
        merged.userRenamed = true
        context.insert(merged)
        var newIndex = 0
        var combinedText = ""
        var firstClean = ""
        for source in valid {
            for page in pages(for: source) {
                let copy = Page(documentID: merged.id, index: newIndex, rawFileName: "")
                context.insert(copy)
                let rawName = VaultPaths.rawName(copy.id)
                let cleanName = VaultPaths.cleanName(copy.id)
                let rectName = VaultPaths.rectName(copy.id)
                do {
                    try await vault.copyFile(docID: source.id, fromName: page.rawFileName, toDocID: merged.id, toName: rawName)
                    try await vault.copyFile(docID: source.id, fromName: page.cleanFileName, toDocID: merged.id, toName: cleanName)
                    if !page.rectFileName.isEmpty {
                        try? await vault.copyFile(docID: source.id, fromName: page.rectFileName, toDocID: merged.id, toName: rectName)
                        copy.rectFileName = rectName
                    }
                    if await vault.exists(docID: source.id, name: VaultPaths.ocrName(page.id)) {
                        try await vault.copyFile(docID: source.id, fromName: VaultPaths.ocrName(page.id), toDocID: merged.id, toName: VaultPaths.ocrName(page.id))
                    }
                    copy.rawFileName = rawName
                    copy.cleanFileName = cleanName
                    copy.width = page.width
                    copy.height = page.height
                    copy.presetRaw = page.presetRaw
                    copy.qualityScore = page.qualityScore
                    copy.dHash = page.dHash
                    copy.contentHash = page.contentHash
                    copy.ocrText = page.ocrText
                    copy.ocrConfidence = page.ocrConfidence
                    copy.stageRaw = page.stageRaw
                    copy.updatedAt = Date()
                    if firstClean.isEmpty { firstClean = cleanName }
                    if !page.ocrText.isEmpty { combinedText += page.ocrText + "\n" }
                    newIndex += 1
                } catch {
                    context.delete(copy)
                }
            }
        }
        merged.coverFileName = firstClean
        merged.pageCount = newIndex
        merged.ocrText = combinedText.trimmingCharacters(in: .whitespacesAndNewlines)
        merged.summary = String(format: String(localized: "Merged document with %lld pages."), newIndex)
        merged.updatedAt = Date()
        if newIndex == 0 {
            context.delete(merged)
            try? context.save()
            bump()
            return nil
        }
        try? context.save()
        for source in valid {
            source.deletedAt = Date()
            source.updatedAt = Date()
            SpotlightIndexer.remove(documentID: source.id)
        }
        try? context.save()
        await writeMeta(document: merged)
        SpotlightIndexer.index(document: merged, text: merged.ocrText)
        bump()
        return merged
    }

    func saveErasedCopy(from document: Document, page: Page, erased: CGImage) async -> Document? {
        isBusy = true
        busyStatus = String(localized: "Saving blank copy…")
        defer { isBusy = false; busyStatus = "" }
        let blank = Document(title: String(format: String(localized: "%@ — Blank"), document.title), folder: document.folder, source: .blank)
        blank.userRenamed = true
        context.insert(blank)
        let newPage = Page(documentID: blank.id, index: 0, rawFileName: "")
        context.insert(newPage)
        guard let rawData = ImageCodec.jpegData(erased, quality: 0.92), let cleanData = ImageCodec.jpegData(erased, quality: 0.9) else {
            context.delete(newPage)
            context.delete(blank)
            bump()
            return nil
        }
        let rawName = VaultPaths.rawName(newPage.id)
        let cleanName = VaultPaths.cleanName(newPage.id)
        let erasedName = VaultPaths.erasedName(newPage.id)
        do {
            try await vault.write(rawData, docID: blank.id, name: rawName, overwrite: true)
            try await vault.write(cleanData, docID: blank.id, name: cleanName, overwrite: true)
            if let png = ImageCodec.pngData(erased) {
                try? await vault.write(png, docID: blank.id, name: erasedName, overwrite: true)
            }
        } catch {
            context.delete(newPage)
            context.delete(blank)
            bump()
            return nil
        }
        newPage.rawFileName = rawName
        newPage.cleanFileName = cleanName
        newPage.erasedFileName = erasedName
        newPage.width = erased.width
        newPage.height = erased.height
        newPage.presetRaw = page.presetRaw
        newPage.stage = .cleaned
        var text = ""
        if let recognized = try? await ocr.recognize(erased) {
            text = recognized.fullText
            newPage.ocrText = text
            newPage.ocrConfidence = recognized.averageConfidence
            newPage.stage = .ready
            if let data = try? JSONEncoder().encode(recognized) {
                _ = try? await vault.write(data, docID: blank.id, name: VaultPaths.ocrName(newPage.id), overwrite: true)
            }
        } else {
            newPage.stage = .partial
        }
        newPage.updatedAt = Date()
        blank.coverFileName = cleanName
        blank.pageCount = 1
        blank.ocrText = text
        blank.tags = document.tags
        blank.summary = String(localized: "Blank copy with handwriting erased.")
        blank.updatedAt = Date()
        try? context.save()
        await writeMeta(document: blank)
        SpotlightIndexer.index(document: blank, text: blank.ocrText)
        bump()
        return blank
    }

    func makeIDCopyPDF(for document: Document, purpose: String, frontIndex: Int, backIndex: Int?) async throws -> Data {
        let allPages = pages(for: document)
        guard frontIndex >= 0, frontIndex < allPages.count else { throw CocoaError(.fileNoSuchFile) }
        let frontPage = allPages[frontIndex]
        let frontURL = VaultPaths.fileURL(docID: document.id, name: frontPage.cleanFileName)
        guard let frontData = try? Data(contentsOf: frontURL), let frontImage = UIImage(data: frontData) else { throw CocoaError(.fileReadUnknown) }
        var backImage: UIImage?
        if let backIndex, backIndex >= 0, backIndex < allPages.count {
            let backPage = allPages[backIndex]
            let backURL = VaultPaths.fileURL(docID: document.id, name: backPage.cleanFileName)
            if let data = try? Data(contentsOf: backURL), let image = UIImage(data: data) {
                backImage = image
            }
        }
        return try PDFExporter.makeIDCopyPDF(front: frontImage, back: backImage, purpose: purpose)
    }

    func reorderPages(_ document: Document, pages ordered: [Page]) {
        for (index, page) in ordered.enumerated() {
            page.index = index
            page.updatedAt = Date()
        }
        if let first = ordered.first, !first.cleanFileName.isEmpty {
            document.coverFileName = first.cleanFileName
        }
        document.updatedAt = Date()
        try? context.save()
        bump()
    }

    func deletePage(_ page: Page, from document: Document) async {
        let pageID = page.id
        let remaining = pages(for: document).filter { $0.id != pageID }
        context.delete(page)
        for (index, item) in remaining.enumerated() {
            item.index = index
        }
        document.pageCount = remaining.count
        document.ocrText = remaining.map(\.ocrText).filter { !$0.isEmpty }.joined(separator: "\n")
        if let first = remaining.first {
            document.coverFileName = first.cleanFileName
        } else {
            document.coverFileName = ""
        }
        document.updatedAt = Date()
        if remaining.isEmpty {
            document.deletedAt = Date()
        }
        try? context.save()
        await vault.deleteFile(docID: document.id, name: page.rawFileName)
        await vault.deleteFile(docID: document.id, name: page.cleanFileName)
        await vault.deleteFile(docID: document.id, name: page.rectFileName)
        await vault.deleteFile(docID: document.id, name: page.erasedFileName)
        await vault.deleteFile(docID: document.id, name: VaultPaths.ocrName(pageID))
        await ImageCache.shared.removeAll()
        bump()
    }

    func rotatePage(_ page: Page, in document: Document) async {
        guard !page.cleanFileName.isEmpty else { return }
        let cleanURL = VaultPaths.fileURL(docID: document.id, name: page.cleanFileName)
        let rawURL = VaultPaths.fileURL(docID: document.id, name: page.rawFileName)
        guard let cleanData = try? Data(contentsOf: cleanURL), let cleanCG = ImageCodec.cgImage(from: cleanData),
              let rotatedClean = ImageCodec.rotate(cleanCG, clockwise: true) else { return }
        let rotation = page.rotation + 1
        let suffix = "_r\(rotation)"
        let newCleanName = "p3_clean_\(page.id.uuidString)\(suffix).jpg"
        var newRawName = "p0_raw_\(page.id.uuidString)\(suffix).jpg"
        if let data = ImageCodec.jpegData(rotatedClean, quality: 0.9) {
            _ = try? await vault.write(data, docID: document.id, name: newCleanName, overwrite: true)
        }
        if let rawData = try? Data(contentsOf: rawURL), let rawCG = ImageCodec.cgImage(from: rawData), let rotatedRaw = ImageCodec.rotate(rawCG, clockwise: true), let data = ImageCodec.jpegData(rotatedRaw, quality: 0.92) {
            _ = try? await vault.write(data, docID: document.id, name: newRawName, overwrite: true)
        } else {
            newRawName = page.rawFileName
        }
        let oldClean = page.cleanFileName
        let oldRaw = page.rawFileName
        page.rotation = rotation
        page.cleanFileName = newCleanName
        page.rawFileName = newRawName
        page.width = rotatedClean.width
        page.height = rotatedClean.height
        page.updatedAt = Date()
        if let recognized = try? await ocr.recognize(rotatedClean) {
            page.ocrText = recognized.fullText
            page.ocrConfidence = recognized.averageConfidence
            if let encoded = try? JSONEncoder().encode(recognized) {
                _ = try? await vault.write(encoded, docID: document.id, name: VaultPaths.ocrName(page.id), overwrite: true)
            }
        }
        if document.coverFileName == oldClean { document.coverFileName = newCleanName }
        refreshAggregates(for: document)
        document.updatedAt = Date()
        try? context.save()
        await vault.deleteFile(docID: document.id, name: oldClean)
        if oldRaw != newRawName { await vault.deleteFile(docID: document.id, name: oldRaw) }
        await ImageCache.shared.removeAll()
        bump()
    }

    func parseReceipts(for document: Document) async -> [ReceiptRow] {
        let docID = document.id
        let fieldDescriptor = FetchDescriptor<ExtractedField>(predicate: #Predicate { $0.documentID == docID })
        let fields = (try? context.fetch(fieldDescriptor)) ?? []
        var rows: [ReceiptRow] = []
        for page in pages(for: document) {
            let pageFields = fields.filter { $0.pageID == page.id }
            func value(_ kind: String) -> String? {
                guard let raw = pageFields.first(where: { $0.kind == kind })?.value.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
                return raw
            }
            let parsed = ReceiptParser.parse(text: page.ocrText)
            let row = ReceiptRow(
                id: page.id.uuidString,
                pageID: page.id,
                pageIndex: page.index + 1,
                merchant: value("merchant") ?? parsed.merchant,
                date: value("date") ?? parsed.date,
                total: value("total") ?? parsed.total,
                tax: value("tax") ?? parsed.tax,
                category: value("category") ?? parsed.category
            )
            rows.append(row)
        }
        return rows
    }

    func saveReceiptRows(_ rows: [ReceiptRow], for document: Document) {
        let docID = document.id
        let fieldDescriptor = FetchDescriptor<ExtractedField>(predicate: #Predicate { $0.documentID == docID })
        for field in (try? context.fetch(fieldDescriptor)) ?? [] {
            context.delete(field)
        }
        for row in rows {
            let pairs: [(String, String)] = [
                ("merchant", row.merchant), ("date", row.date), ("total", row.total), ("tax", row.tax), ("category", row.category)
            ]
            for (kind, value) in pairs {
                let field = ExtractedField(pageID: row.pageID, documentID: docID, kind: kind, value: value, confidence: 1.0)
                field.userOverridden = true
                field.engineRaw = EngineTag.appleVision.rawValue
                context.insert(field)
            }
        }
        document.updatedAt = Date()
        try? context.save()
        bump()
    }

    private func defaultTitle(for source: SourceKind) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return String(format: String(localized: "Scan %@"), formatter.string(from: Date()))
    }

    private func sanitizedFileName(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        let cleaned = name.components(separatedBy: invalid).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String((cleaned.isEmpty ? "Papercrisp Scan" : cleaned).prefix(70))
    }

    private func detectDuplicate(for document: Document) {
        guard let first = pages(for: document).first, !first.dHash.isEmpty else { return }
        let others = allDocuments().filter { $0.id != document.id }
        for other in others {
            guard let otherPage = pages(for: other).first, !otherPage.dHash.isEmpty else { continue }
            if hammingDistance(first.dHash, otherPage.dHash) <= 6 {
                duplicateNotice = String(format: String(localized: "This looks like a page you already scanned: %@"), other.title)
                return
            }
        }
        duplicateNotice = nil
    }

    private func writeMeta(document: Document) async {
        let snapshot = MetaSnapshot(id: document.id, title: document.title, folder: document.folderRaw, tags: document.tags, source: document.sourceRaw, pageCount: document.pageCount, updatedAt: document.updatedAt, engineVersion: "crisp-1.0")
        if let data = try? JSONEncoder().encode(snapshot) {
            _ = try? await vault.write(data, docID: document.id, name: VaultPaths.metaName(document.id), overwrite: true)
        }
    }
}
