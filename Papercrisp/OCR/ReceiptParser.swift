import Foundation

enum ReceiptCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case groceries, dining, officeSupplies, transportation, shopping, health, utilities, entertainment, other
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .groceries: return String(localized: "Groceries")
        case .dining: return String(localized: "Dining")
        case .officeSupplies: return String(localized: "Office Supplies")
        case .transportation: return String(localized: "Transportation")
        case .shopping: return String(localized: "Shopping")
        case .health: return String(localized: "Health")
        case .utilities: return String(localized: "Utilities")
        case .entertainment: return String(localized: "Entertainment")
        case .other: return String(localized: "Other")
        }
    }
}

struct ReceiptData: Codable, Equatable, Sendable {
    var merchant: String
    var date: String
    var total: String
    var tax: String
    var category: String

    static let empty = ReceiptData(merchant: "", date: "", total: "", tax: "", category: ReceiptCategory.other.rawValue)
}

struct ReceiptRow: Identifiable, Equatable, Sendable {
    var id: String
    var pageID: UUID
    var pageIndex: Int
    var merchant: String
    var date: String
    var total: String
    var tax: String
    var category: String
}

enum ReceiptParser {
    static func parse(text: String, date now: Date = Date()) -> ReceiptData {
        let merchant = TextExtraction.merchant(from: text) ?? ""
        let date = TextExtraction.dateString(from: text, now: now) ?? ""
        let total = TextExtraction.total(from: text) ?? ""
        let tax = TextExtraction.tax(from: text) ?? ""
        let category = category(merchant: merchant, text: text)
        return ReceiptData(merchant: merchant, date: date, total: total, tax: tax, category: category.rawValue)
    }

    static func category(merchant: String, text: String) -> ReceiptCategory {
        let haystack = (merchant + " " + text).lowercased()
        let groups: [(ReceiptCategory, [String])] = [
            (.groceries, ["grocery", "market", "supermarket", "whole foods", "trader joe", "kroger", "safeway", "publix", "aldi", "food lion"]),
            (.dining, ["restaurant", "cafe", "coffee", "starbucks", "mcdonald", "chipotle", "pizza", "diner", "grill", "bakery", "doordash", "uber eats"]),
            (.officeSupplies, ["staples", "office depot", "office max", "paper", "printer", "ink", "amazon business"]),
            (.transportation, ["shell", "chevron", "exxon", "mobil", "bp ", "gas", "fuel", "parking", "uber", "lyft", "transit", "metro", "toll"]),
            (.health, ["pharmacy", "cvs", "walgreens", "clinic", "dental", "medical", "hospital", "prescription", "vitamin", "urgent care"]),
            (.utilities, ["electric", "water", "utility", "internet", "comcast", "verizon", "at&t", "t-mobile", "gas bill"]),
            (.entertainment, ["cinema", "movie", "theater", "museum", "ticket", "concert", "spotify", "netflix", "game"]),
            (.shopping, ["target", "walmart", "costco", "best buy", "home depot", "lowe", "macy", "nike", "store", "shop", "mall", "amazon"]),
        ]
        for (category, keywords) in groups {
            if keywords.contains(where: { haystack.contains($0) }) { return category }
        }
        return .other
    }
}
