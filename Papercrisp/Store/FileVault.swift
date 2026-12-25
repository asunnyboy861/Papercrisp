import Foundation
import UIKit

enum VaultPaths {
    static let root: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Scans", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        }
        return dir
    }()

    static func documentDir(_ docID: UUID) -> URL {
        root.appendingPathComponent(docID.uuidString, isDirectory: true)
    }

    static func fileURL(docID: UUID, name: String) -> URL {
        documentDir(docID).appendingPathComponent(name)
    }

    static func exportsDir(_ docID: UUID) -> URL {
        documentDir(docID).appendingPathComponent("exports", isDirectory: true)
    }

    static func rawName(_ pageID: UUID) -> String { "p0_raw_\(pageID.uuidString).jpg" }
    static func rectName(_ pageID: UUID) -> String { "p1_rect_\(pageID.uuidString).jpg" }
    static func cleanName(_ pageID: UUID) -> String { "p3_clean_\(pageID.uuidString).jpg" }
    static func erasedName(_ pageID: UUID) -> String { "p3e_erased_\(pageID.uuidString).png" }
    static func ocrName(_ pageID: UUID) -> String { "p4_text_\(pageID.uuidString).json" }
    static func metaName(_ docID: UUID) -> String { "p5_meta.json" }
}

actor FileVault {
    static let shared = FileVault()

    func documentDir(_ docID: UUID) throws -> URL {
        let dir = VaultPaths.documentDir(docID)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        }
        return dir
    }

    @discardableResult
    func write(_ data: Data, docID: UUID, name: String, overwrite: Bool = true) throws -> String {
        let dir = try documentDir(docID)
        let url = dir.appendingPathComponent(name)
        if !overwrite && FileManager.default.fileExists(atPath: url.path) {
            throw CocoaError(.fileWriteFileExists)
        }
        let tmp = dir.appendingPathComponent(name + ".tmp-\(UUID().uuidString)")
        try data.write(to: tmp, options: [.atomic, .completeFileProtection])
        if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
        try FileManager.default.moveItem(at: tmp, to: url)
        return name
    }

    func writeText(_ text: String, docID: UUID, name: String, overwrite: Bool = true) throws -> String {
        try write(Data(text.utf8), docID: docID, name: name, overwrite: overwrite)
    }

    func read(docID: UUID, name: String) throws -> Data {
        try Data(contentsOf: VaultPaths.fileURL(docID: docID, name: name))
    }

    func exists(docID: UUID, name: String) -> Bool {
        FileManager.default.fileExists(atPath: VaultPaths.fileURL(docID: docID, name: name).path)
    }

    func copyFile(docID: UUID, fromName: String, toDocID: UUID, toName: String) throws {
        let data = try read(docID: docID, name: fromName)
        try write(data, docID: toDocID, name: toName, overwrite: true)
    }

    func deleteFile(docID: UUID, name: String) {
        try? FileManager.default.removeItem(at: VaultPaths.fileURL(docID: docID, name: name))
    }

    func deleteDocument(_ docID: UUID) {
        try? FileManager.default.removeItem(at: VaultPaths.documentDir(docID))
    }

    func exportsDirectory(_ docID: UUID) throws -> URL {
        let dir = VaultPaths.exportsDir(docID)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete])
        }
        return dir
    }

    func writeTempExport(_ data: Data, fileName: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("PapercrispExports", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        let url = dir.appendingPathComponent(fileName)
        try data.write(to: url, options: [.atomic])
        return url
    }

    func purgeDerived(docID: UUID) throws {
        let dir = try documentDir(docID)
        for name in (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [] {
            if name.hasPrefix("p1_") || name.hasPrefix("p2_") || name.hasPrefix("p4_") || name.hasPrefix("p3e_") || name == "exports" {
                try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
            }
        }
    }
}

actor ImageCache {
    static let shared = ImageCache()
    private let cache = NSCache<NSString, UIImage>()

    func image(docID: UUID, name: String, maxDimension: CGFloat? = nil) -> UIImage? {
        guard !name.isEmpty else { return nil }
        let key = "\(docID.uuidString)/\(name)/\(Int(maxDimension ?? 0))" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let url = VaultPaths.fileURL(docID: docID, name: name)
        guard let data = try? Data(contentsOf: url), let image = UIImage(data: data) else { return nil }
        let result: UIImage
        if let maxDimension, max(image.size.width, image.size.height) > maxDimension {
            result = ImageCodec.resized(image, maxDimension: maxDimension)
        } else {
            result = image
        }
        cache.setObject(result, forKey: key)
        return result
    }

    func evict(docID: UUID, name: String) {
        cache.removeObject(forKey: "\(docID.uuidString)/\(name)/0" as NSString)
    }

    func removeAll() {
        cache.removeAllObjects()
    }
}
