import Foundation

enum ProductKind: String, CaseIterable, Identifiable, Sendable {
    case monthly, yearly, lifetime, pack100, pack400, pack1000
    var id: String { rawValue }

    var productID: String {
        switch self {
        case .monthly: return ProductCatalog.monthlyID
        case .yearly: return ProductCatalog.yearlyID
        case .lifetime: return ProductCatalog.lifetimeID
        case .pack100: return ProductCatalog.pack100ID
        case .pack400: return ProductCatalog.pack400ID
        case .pack1000: return ProductCatalog.pack1000ID
        }
    }

    var title: String {
        switch self {
        case .monthly: return String(localized: "Pro Monthly")
        case .yearly: return String(localized: "Pro Yearly")
        case .lifetime: return String(localized: "Pro Lifetime")
        case .pack100: return String(localized: "100 AI Credits")
        case .pack400: return String(localized: "400 AI Credits")
        case .pack1000: return String(localized: "1,000 AI Credits")
        }
    }

    var fallbackPrice: String {
        switch self {
        case .monthly: return "$3.99"
        case .yearly: return "$19.99"
        case .lifetime: return "$49.99"
        case .pack100: return "$4.99"
        case .pack400: return "$14.99"
        case .pack1000: return "$29.99"
        }
    }

    var periodSuffix: String {
        switch self {
        case .monthly: return String(localized: "/ month")
        case .yearly: return String(localized: "/ year")
        case .lifetime: return String(localized: "one-time")
        case .pack100, .pack400, .pack1000: return String(localized: "one-time")
        }
    }

    var credits: Int {
        switch self {
        case .pack100: return 100
        case .pack400: return 400
        case .pack1000: return 1000
        default: return 0
        }
    }

    var isConsumable: Bool { credits > 0 }

    var isSubscription: Bool {
        self == .monthly || self == .yearly
    }

    var perks: [String] {
        switch self {
        case .yearly, .monthly:
            return [
                String(localized: "Unlimited Print Again handwriting erase"),
                String(localized: "Unlimited receipts, batch up to 25, CSV + XLSX"),
                String(localized: "60 AI credits every month"),
                String(localized: "Unlimited BYO API key use")
            ]
        case .lifetime:
            return [
                String(localized: "All on-device Pro tools forever"),
                String(localized: "Unlimited receipts and Print Again"),
                String(localized: "Unlimited BYO API key use"),
                String(localized: "Cloud AI credits sold separately")
            ]
        case .pack100, .pack400, .pack1000:
            return [String(localized: "Credits never expire")]
        }
    }
}

enum ProductCatalog {
    static let prefix = "com.zzoutuo.Papercrisp"
    static let monthlyID = prefix + ".pro.monthly"
    static let yearlyID = prefix + ".pro.yearly"
    static let lifetimeID = prefix + ".pro.lifetime"
    static let pack100ID = prefix + ".credits.100"
    static let pack400ID = prefix + ".credits.400"
    static let pack1000ID = prefix + ".credits.1000"
    static let subscriptionIDs = [monthlyID, yearlyID]
    static let allIDs = [monthlyID, yearlyID, lifetimeID, pack100ID, pack400ID, pack1000ID]
    static let proKinds: [ProductKind] = [.yearly, .monthly, .lifetime]
    static let packKinds: [ProductKind] = [.pack100, .pack400, .pack1000]

    static func kind(for productID: String) -> ProductKind? {
        ProductKind.allCases.first { $0.productID == productID }
    }
}
