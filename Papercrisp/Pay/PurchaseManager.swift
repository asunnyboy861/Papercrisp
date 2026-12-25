import Foundation
import StoreKit

@MainActor
final class PurchaseManager: ObservableObject {
    static let shared = PurchaseManager()

    enum Tier: String, Sendable {
        case free, proMonthly, proYearly, lifetime

        var isPro: Bool { self != .free }

        var displayName: String {
            switch self {
            case .free: return String(localized: "Free plan")
            case .proMonthly: return String(localized: "Pro Monthly")
            case .proYearly: return String(localized: "Pro Yearly")
            case .lifetime: return String(localized: "Pro Lifetime")
            }
        }
    }

    @Published private(set) var tier: Tier = .free
    @Published private(set) var isPro: Bool = false
    @Published private(set) var credits: Int = 0
    @Published private(set) var products: [Product] = []
    @Published var isLoading: Bool = false
    @Published var loadError: String?
    @Published var purchaseMessage: String?
    @Published var purchaseError: String?
    @Published var isPurchasing: Bool = false

    private var transactionListener: Task<Void, Never>?

    private init() {
        credits = CreditLedger.ensureTrial()
        transactionListener = listenForTransactions()
        Task { await refreshAll() }
    }

    deinit {
        transactionListener?.cancel()
    }

    func product(for kind: ProductKind) -> Product? {
        products.first { $0.id == kind.productID }
    }

    func displayPrice(for kind: ProductKind) -> String {
        product(for: kind)?.displayPrice ?? kind.fallbackPrice
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: ProductCatalog.allIDs)
            products = loaded.sorted { $0.price < $1.price }
            loadError = nil
        } catch {
            loadError = String(localized: "Store is unavailable right now. Please try again.")
        }
    }

    func refreshAll() async {
        await refreshEntitlements()
        refreshCredits()
        if products.isEmpty && loadError == nil {
            await loadProducts()
        }
    }

    func refreshEntitlements() async {
        var detected: Tier = .free
        if let result = await Transaction.currentEntitlement(for: ProductCatalog.lifetimeID),
           case .verified(let transaction) = result,
           transaction.revocationDate == nil {
            detected = .lifetime
        } else if let result = await Transaction.currentEntitlement(for: ProductCatalog.yearlyID),
                  case .verified(let transaction) = result,
                  transaction.revocationDate == nil {
            detected = .proYearly
        } else if let result = await Transaction.currentEntitlement(for: ProductCatalog.monthlyID),
                  case .verified(let transaction) = result,
                  transaction.revocationDate == nil {
            detected = .proMonthly
        }
        if detected != tier {
            tier = detected
            isPro = detected.isPro
        }
        if detected == .proMonthly || detected == .proYearly {
            if CreditLedger.grantMonthlyIfDue() > 0 {
                refreshCredits()
            }
        }
    }

    func refreshCredits() {
        credits = CreditLedger.balance
    }

    func purchase(_ kind: ProductKind) async -> Bool {
        purchaseError = nil
        purchaseMessage = nil
        guard let product = product(for: kind) else {
            if products.isEmpty { await loadProducts() }
            guard let retryProduct = product(for: kind) else {
                purchaseError = String(localized: "This purchase isn't available yet. Please try again later.")
                return false
            }
            return await purchaseProduct(retryProduct)
        }
        return await purchaseProduct(product)
    }

    private func purchaseProduct(_ product: Product) async -> Bool {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await apply(transaction)
                    await transaction.finish()
                    purchaseMessage = String(localized: "Purchase complete. Thank you!")
                    return true
                case .unverified:
                    purchaseError = String(localized: "We couldn't verify this purchase. Please try Restore Purchases.")
                    return false
                }
            case .pending:
                purchaseMessage = String(localized: "Purchase is pending approval.")
                return false
            case .userCancelled:
                return false
            @unknown default:
                return false
            }
        } catch {
            purchaseError = String(localized: "Purchase failed. Please try again.")
            return false
        }
    }

    func restorePurchases() async {
        isPurchasing = true
        purchaseError = nil
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshAll()
            if isPro {
                purchaseMessage = String(localized: "Purchases restored.")
            } else {
                purchaseMessage = String(localized: "No active purchases were found for this Apple ID.")
            }
        } catch {
            purchaseError = String(localized: "Restore failed. Please check your connection and try again.")
        }
    }

    private func apply(_ transaction: Transaction) async {
        if let kind = ProductCatalog.kind(for: transaction.productID) {
            if kind.isConsumable {
                if CreditLedger.markProcessed(transaction.id.description) {
                    CreditLedger.add(kind.credits)
                }
            }
        }
        await refreshEntitlements()
        refreshCredits()
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await MainActor.run {
                    _ = Task { @MainActor [weak self] in
                        await self?.apply(transaction)
                    }
                }
                await transaction.finish()
            }
        }
    }

    @discardableResult
    func spendCredits(_ amount: Int) -> Bool {
        guard CreditLedger.spend(amount) else { return false }
        refreshCredits()
        return true
    }

    func refundCredits(_ amount: Int) {
        CreditLedger.refund(amount)
        refreshCredits()
    }
}
