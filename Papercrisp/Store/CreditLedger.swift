import Foundation

enum CreditLedger {
    private static let defaults = UserDefaults.standard
    private static let balanceKey = "credits.balance"
    private static let trialKey = "credits.trialGranted"
    private static let lastGrantKey = "credits.lastMonthlyGrant"
    private static let processedKey = "credits.processedTransactions"
    static let trialAmount = 20
    static let monthlyGrant = 60

    static var balance: Int {
        defaults.integer(forKey: balanceKey)
    }

    @discardableResult
    static func ensureTrial() -> Int {
        if !defaults.bool(forKey: trialKey) {
            defaults.set(true, forKey: trialKey)
            defaults.set(defaults.integer(forKey: balanceKey) + trialAmount, forKey: balanceKey)
        }
        return balance
    }

    static func add(_ amount: Int) {
        guard amount > 0 else { return }
        defaults.set(balance + amount, forKey: balanceKey)
    }

    @discardableResult
    static func spend(_ amount: Int) -> Bool {
        guard amount > 0 else { return true }
        let current = balance
        guard current >= amount else { return false }
        defaults.set(current - amount, forKey: balanceKey)
        return true
    }

    static func refund(_ amount: Int) {
        add(amount)
    }

    static func markProcessed(_ transactionID: String) -> Bool {
        var processed = defaults.stringArray(forKey: processedKey) ?? []
        if processed.contains(transactionID) { return false }
        processed.append(transactionID)
        if processed.count > 200 { processed.removeFirst(processed.count - 200) }
        defaults.set(processed, forKey: processedKey)
        return true
    }

    @discardableResult
    static func grantMonthlyIfDue(now: Date = Date()) -> Int {
        let last = defaults.object(forKey: lastGrantKey) as? Date
        if let last {
            let days = now.timeIntervalSince(last) / 86400
            if days < 28 { return 0 }
        }
        add(monthlyGrant)
        defaults.set(now, forKey: lastGrantKey)
        return monthlyGrant
    }

    static func eraseUsedThisMonth(now: Date = Date()) -> Int {
        defaults.integer(forKey: "usage.erase.\(periodKey(now))")
    }

    static func incrementErase(now: Date = Date()) -> Int {
        let key = "usage.erase.\(periodKey(now))"
        let next = defaults.integer(forKey: key) + 1
        defaults.set(next, forKey: key)
        return next
    }

    static func receiptUsedToday(now: Date = Date()) -> Int {
        defaults.integer(forKey: "usage.receipt.\(dayKey(now))")
    }

    static func incrementReceipt(now: Date = Date()) -> Int {
        let key = "usage.receipt.\(dayKey(now))"
        let next = defaults.integer(forKey: key) + 1
        defaults.set(next, forKey: key)
        return next
    }

    static func periodKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"
        return formatter.string(from: date)
    }

    static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

enum CreditCost {
    static func cost(for task: String, scopeCount: Int = 1) -> Int {
        switch task {
        case "ask": return scopeCount > 1 ? 2 : 1
        case "autoTitle", "transcribe", "translate", "verifyErase": return 1
        case "receipt": return 1
        case "contract", "compare": return 2
        case "askMultiDoc": return 2
        default: return 1
        }
    }
}
