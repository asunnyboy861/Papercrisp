import Foundation
import SwiftData
import CoreGraphics

enum FolderKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case inbox, receipts, taxes, school, medical, legal, ids, contracts, home, other
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .inbox: return String(localized: "Inbox")
        case .receipts: return String(localized: "Receipts")
        case .taxes: return String(localized: "Taxes")
        case .school: return String(localized: "School")
        case .medical: return String(localized: "Medical")
        case .legal: return String(localized: "Legal")
        case .ids: return String(localized: "IDs")
        case .contracts: return String(localized: "Contracts")
        case .home: return String(localized: "Home")
        case .other: return String(localized: "Other")
        }
    }

    var systemImage: String {
        switch self {
        case .inbox: return "tray"
        case .receipts: return "receipt"
        case .taxes: return "percent"
        case .school: return "graduationcap"
        case .medical: return "cross.case"
        case .legal: return "building.columns"
        case .ids: return "person.text.rectangle"
        case .contracts: return "signature"
        case .home: return "house"
        case .other: return "folder"
        }
    }
}

enum SourceKind: String, Codable, Sendable {
    case camera, photo, share, pdfImport, merged, blank
}

enum PageStage: String, Codable, Sendable {
    case captured, rectified, cleaned, ocrDone, ready, partial, failed
}

enum EngineTag: String, Codable, Sendable {
    case appleVision, appleFM, appleTranslation, glm, byo, rule, local

    var shortLabel: String {
        switch self {
        case .appleVision: return String(localized: "On-device Vision")
        case .appleFM: return String(localized: "On-device AI")
        case .appleTranslation: return String(localized: "On-device translation")
        case .glm: return "GLM-5.3-Flash"
        case .byo: return String(localized: "Your API key")
        case .rule, .local: return String(localized: "On-device")
        }
    }
}

enum PresetKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case auto, original, enhance, blackWhite, grayscale, screen, idCard, book
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .auto: return String(localized: "Auto")
        case .original: return String(localized: "Original")
        case .enhance: return String(localized: "Enhance")
        case .blackWhite: return String(localized: "Black & White")
        case .grayscale: return String(localized: "Grayscale")
        case .screen: return String(localized: "Screen")
        case .idCard: return String(localized: "ID Card")
        case .book: return String(localized: "Book")
        }
    }
}

enum ScanMode: String, CaseIterable, Identifiable, Sendable {
    case docs, receipts, ids
    var id: String { rawValue }

    var title: String {
        switch self {
        case .docs: return String(localized: "Docs")
        case .receipts: return String(localized: "Receipts")
        case .ids: return String(localized: "ID")
        }
    }

    var folderHint: FolderKind? {
        switch self {
        case .docs: return nil
        case .receipts: return .receipts
        case .ids: return .ids
        }
    }
}

struct OCRDocument: Codable, Sendable {
    struct Word: Codable, Sendable {
        var text: String
        var confidence: Float
        var box: CGRect
    }
    struct Paragraph: Codable, Sendable {
        var text: String
        var box: CGRect
    }
    struct Table: Codable, Sendable {
        var rows: [[String]]
    }
    var fullText: String
    var paragraphs: [Paragraph]
    var tables: [Table]
    var words: [Word]
    var detectedLanguage: String

    static let empty = OCRDocument(fullText: "", paragraphs: [], tables: [], words: [], detectedLanguage: "en")

    func confidentPrintedWords(threshold: Float) -> [CGRect] {
        words.filter { $0.confidence >= threshold && $0.text.count >= 2 }.map(\.box)
    }

    var averageConfidence: Double {
        guard !words.isEmpty else { return 0 }
        let sum = words.reduce(Float(0)) { $0 + $1.confidence }
        return Double(sum) / Double(words.count)
    }
}

@Model
final class Document {
    @Attribute(.unique) var id: UUID = UUID()
    var title: String = ""
    var folderRaw: String = FolderKind.inbox.rawValue
    var tags: [String] = []
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var pageCount: Int = 0
    var sourceRaw: String = SourceKind.camera.rawValue
    var language: String = "en"
    var isFavorite: Bool = false
    var deletedAt: Date?
    var contentHash: String = ""
    var userRenamed: Bool = false
    var summary: String = ""
    var ocrText: String = ""
    var coverFileName: String = ""

    var folder: FolderKind {
        get { FolderKind(rawValue: folderRaw) ?? .inbox }
        set { folderRaw = newValue.rawValue }
    }

    var source: SourceKind {
        get { SourceKind(rawValue: sourceRaw) ?? .camera }
        set { sourceRaw = newValue.rawValue }
    }

    init(title: String = "", folder: FolderKind = .inbox, source: SourceKind = .camera) {
        self.title = title
        self.folderRaw = folder.rawValue
        self.sourceRaw = source.rawValue
    }
}

@Model
final class Page {
    @Attribute(.unique) var id: UUID = UUID()
    var documentID: UUID = UUID()
    var index: Int = 0
    var stageRaw: String = PageStage.captured.rawValue
    var presetRaw: String = PresetKind.auto.rawValue
    var width: Int = 0
    var height: Int = 0
    var ocrConfidence: Double = 0
    var qualityScore: Double = 0
    var dHash: String = ""
    var contentHash: String = ""
    var rawFileName: String = ""
    var rectFileName: String = ""
    var cleanFileName: String = ""
    var erasedFileName: String = ""
    var ocrText: String = ""
    var rotation: Int = 0
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var stage: PageStage {
        get { PageStage(rawValue: stageRaw) ?? .captured }
        set { stageRaw = newValue.rawValue }
    }

    var preset: PresetKind {
        get { PresetKind(rawValue: presetRaw) ?? .auto }
        set { presetRaw = newValue.rawValue }
    }

    init(documentID: UUID, index: Int, rawFileName: String) {
        self.documentID = documentID
        self.index = index
        self.rawFileName = rawFileName
    }
}

@Model
final class ExtractedField {
    @Attribute(.unique) var id: UUID = UUID()
    var pageID: UUID = UUID()
    var documentID: UUID = UUID()
    var kind: String = "other"
    var value: String = ""
    var confidence: Double = 0
    var bboxX: Double = 0
    var bboxY: Double = 0
    var bboxW: Double = 0
    var bboxH: Double = 0
    var engineRaw: String = EngineTag.appleVision.rawValue
    var userOverridden: Bool = false

    init(pageID: UUID, documentID: UUID, kind: String, value: String, confidence: Double) {
        self.pageID = pageID
        self.documentID = documentID
        self.kind = kind
        self.value = value
        self.confidence = confidence
    }
}

@Model
final class AIProvenance {
    @Attribute(.unique) var id: UUID = UUID()
    var documentID: UUID = UUID()
    var task: String = ""
    var engineRaw: String = EngineTag.rule.rawValue
    var model: String = ""
    var promptVersion: String = "v1"
    var createdAt: Date = Date()
    var tokensIn: Int = 0
    var tokensOut: Int = 0
    var creditCost: Int = 0
    var status: String = "ok"
    var note: String = ""

    init(documentID: UUID, task: String, engine: EngineTag, model: String = "", creditCost: Int = 0, status: String = "ok", note: String = "") {
        self.documentID = documentID
        self.task = task
        self.engineRaw = engine.rawValue
        self.model = model
        self.creditCost = creditCost
        self.status = status
        self.note = note
    }

    var engine: EngineTag {
        EngineTag(rawValue: engineRaw) ?? .rule
    }
}

@Model
final class ChatMessage {
    @Attribute(.unique) var id: UUID = UUID()
    var threadID: UUID = UUID()
    var documentIDs: [UUID] = []
    var role: String = "user"
    var content: String = ""
    var citations: [String] = []
    var engineRaw: String = EngineTag.rule.rawValue
    var createdAt: Date = Date()

    init(threadID: UUID, documentIDs: [UUID], role: String, content: String, citations: [String] = [], engine: EngineTag = .rule) {
        self.threadID = threadID
        self.documentIDs = documentIDs
        self.role = role
        self.content = content
        self.citations = citations
        self.engineRaw = engine.rawValue
        self.createdAt = Date()
    }

    var engine: EngineTag {
        EngineTag(rawValue: engineRaw) ?? .rule
    }
}

@Model
final class ExportRecord {
    @Attribute(.unique) var id: UUID = UUID()
    var documentID: UUID = UUID()
    var format: String = "pdf"
    var fileName: String = ""
    var bytes: Int = 0
    var createdAt: Date = Date()

    init(documentID: UUID, format: String, fileName: String, bytes: Int) {
        self.documentID = documentID
        self.format = format
        self.fileName = fileName
        self.bytes = bytes
    }
}

enum PapercrispSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Document.self, Page.self, ExtractedField.self, AIProvenance.self, ChatMessage.self, ExportRecord.self]
    }
}

enum PapercrispMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [PapercrispSchemaV1.self]
    }
    static var stages: [MigrationStage] {
        []
    }
}
