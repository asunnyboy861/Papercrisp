import Foundation
import CoreSpotlight
import UniformTypeIdentifiers

enum SpotlightIndexer {
    static let domain = "com.zzoutuo.Papercrisp.documents"

    static func index(document: Document, text: String) {
        let attributes = CSSearchableItemAttributeSet(contentType: .pdf)
        attributes.title = document.title
        attributes.contentDescription = String(text.prefix(1000))
        attributes.keywords = document.tags + [document.folder.displayName, "Papercrisp", "scan"]
        attributes.identifier = document.id.uuidString
        let item = CSSearchableItem(uniqueIdentifier: "doc-\(document.id.uuidString)", domainIdentifier: domain, attributeSet: attributes)
        CSSearchableIndex.default().indexSearchableItems([item], completionHandler: nil)
    }

    static func remove(documentID: UUID) {
        CSSearchableIndex.default().deleteSearchableItems(withIdentifiers: ["doc-\(documentID.uuidString)"], completionHandler: nil)
    }
}
