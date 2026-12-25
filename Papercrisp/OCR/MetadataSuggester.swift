import Foundation

struct MetadataSuggestion: Sendable {
    let title: String
    let folder: FolderKind
    let tags: [String]
    let summary: String
}

enum TextExtraction {
    static func normalizedLines(_ text: String) -> [String] {
        text.components(separatedBy: .newlines)
            .map { $0.replacingOccurrences(of: "\u{00A0}", with: " ").trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    static func dateString(from text: String, now: Date = Date()) -> String? {
        let iso = regexFirstGroups(text, pattern: "\\b(20\\d{2})[-/](\\d{1,2})[-/](\\d{1,2})\\b")
        if iso.count == 3, let y = Int(iso[0]), let m = Int(iso[1]), let d = Int(iso[2]), (1...12).contains(m), (1...31).contains(d) {
            return String(format: "%04d-%02d-%02d", y, m, d)
        }
        let numeric = regexFirstGroups(text, pattern: "\\b(\\d{1,2})[/-](\\d{1,2})[/-](\\d{2,4})\\b")
        if numeric.count == 3, let a = Int(numeric[0]), let b = Int(numeric[1]), let yearRaw = Int(numeric[2]) {
            let year = yearRaw < 100 ? 2000 + yearRaw : yearRaw
            var month = a
            var day = b
            if a > 12 && b <= 12 {
                month = b
                day = a
            }
            if (1...12).contains(month), (1...31).contains(day) {
                return String(format: "%04d-%02d-%02d", year, month, day)
            }
        }
        let monthNames = "(Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:t(?:ember)?)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)"
        let monthFirst = regexFirstGroups(text, pattern: "(?i)\\b\(monthNames)\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?,?\\s+(20\\d{2})\\b")
        if monthFirst.count == 3 {
            let combined = "\(monthFirst[0]) \(monthFirst[1]) \(monthFirst[2])"
            if let date = parseDate(combined, formats: ["MMMM d yyyy", "MMM d yyyy"]) {
                return formatDate(date)
            }
        }
        let dayFirst = regexFirstGroups(text, pattern: "(?i)\\b(\\d{1,2})\\s+\(monthNames)\\.?,?\\s+(20\\d{2})\\b")
        if dayFirst.count == 3 {
            let combined = "\(dayFirst[0]) \(dayFirst[1]) \(dayFirst[2])"
            if let date = parseDate(combined, formats: ["d MMMM yyyy", "d MMM yyyy"]) {
                return formatDate(date)
            }
        }
        return nil
    }

    static func parseDate(_ string: String, formats: [String]) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: string) { return date }
        }
        return nil
    }

    static func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func regexFirstGroups(_ text: String, pattern: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = text as NSString
        let range = NSRange(location: 0, length: ns.length)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else { return [] }
        var groups: [String] = []
        if match.numberOfRanges > 1 {
            for index in 1..<match.numberOfRanges {
                let r = match.range(at: index)
                groups.append(r.location == NSNotFound ? "" : ns.substring(with: r))
            }
        }
        return groups
    }

    static func allMatches(_ text: String, pattern: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return [] }
        let ns = text as NSString
        let range = NSRange(location: 0, length: ns.length)
        return regex.matches(in: text, options: [], range: range).map { match in
            (1..<match.numberOfRanges).map { index in
                let r = match.range(at: index)
                return r.location == NSNotFound ? "" : ns.substring(with: r)
            }
        }
    }

    static func moneyValue(_ raw: String) -> Double? {
        let cleaned = raw.replacingOccurrences(of: ",", with: "").replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)
        return Double(cleaned)
    }

    static func formatMoney(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    static func amounts(in line: String) -> [Double] {
        let patterns = ["\\$\\s*([0-9][0-9,]*\\.[0-9]{2})", "\\b([0-9][0-9,]*\\.[0-9]{2})\\b"]
        for pattern in patterns {
            let matches = allMatches(line, pattern: pattern)
            let values = matches.compactMap { $0.first.flatMap(moneyValue) }
            if !values.isEmpty { return values }
        }
        return []
    }

    static func total(from text: String) -> String? {
        let lines = normalizedLines(text)
        var candidates: [Double] = []
        let totalKeywords = ["grand total", "amount due", "balance due", "total due", "total"]
        for line in lines {
            let lower = line.lowercased()
            if lower.contains("subtotal") || lower.contains("sub total") { continue }
            if totalKeywords.contains(where: { lower.contains($0) }) {
                if let value = amounts(in: line).last {
                    candidates.append(value)
                }
            }
        }
        if let best = candidates.max(), best > 0 {
            return formatMoney(best)
        }
        let all = allMatches(text, pattern: "\\$\\s*([0-9][0-9,]*\\.[0-9]{2})")
            .compactMap { $0.first.flatMap(moneyValue) }
        if let best = all.max(), best > 0 {
            return formatMoney(best)
        }
        return nil
    }

    static func tax(from text: String) -> String? {
        let lines = normalizedLines(text)
        for line in lines.reversed() {
            let lower = line.lowercased()
            guard lower.contains("tax") else { continue }
            if lower.contains("taxable") || lower.contains("tax id") || lower.contains("tax exempt") { continue }
            if let value = amounts(in: line).last, value > 0, value < 100000 {
                return formatMoney(value)
            }
        }
        let lowerText = text.lowercased()
        if lowerText.contains("subtotal") && lowerText.contains("tax") && lowerText.contains("total") {
            let matches = allMatches(text, pattern: "\\$?\\s*([0-9][0-9,]*\\.[0-9]{2})").compactMap { $0.first.flatMap(moneyValue) }
            if matches.count >= 3 {
                let candidate = matches[matches.count - 2]
                if candidate > 0 && candidate < 100000 {
                    return formatMoney(candidate)
                }
            }
        }
        return nil
    }

    static func merchant(from text: String) -> String? {
        let lines = normalizedLines(text)
        let blocked = ["receipt", "invoice", "thank", "tel", "phone", "www.", "http", "cashier", "store #", "order", "date", "time", "subtotal", "total", "tax", "cash", "change", "visa", "mastercard", "amex", "discover", "card", "auth", "sale", "welcome"]
        for line in lines.prefix(12) {
            let lower = line.lowercased()
            if blocked.contains(where: { lower.contains($0) }) { continue }
            let letters = line.filter { $0.isLetter }.count
            let digits = line.filter { $0.isNumber }.count
            guard letters >= 2, digits <= letters, line.count <= 42 else { continue }
            if line.contains("@") || line.contains(":") && !line.contains(" ") { continue }
            return line
        }
        return nil
    }

    static func firstMeaningfulLine(from text: String) -> String? {
        let blocked = ["name:", "date:", "class:", "period:", "teacher:", "student:", "score:", "page ", "worksheet", "answer key"]
        for line in normalizedLines(text).prefix(10) {
            let lower = line.lowercased()
            let letters = line.filter { $0.isLetter }.count
            guard letters >= 3 else { continue }
            if blocked.contains(where: { lower.hasPrefix($0) }) { continue }
            let words = line.split(separator: " ").prefix(7).joined(separator: " ")
            let trimmed = words.trimmingCharacters(in: CharacterSet(charactersIn: "-–—:;,. "))
            if trimmed.count >= 3 { return String(trimmed.prefix(44)) }
        }
        return nil
    }
}

enum MetadataSuggester {
    static func suggest(text: String, pageCount: Int, hint: FolderKind? = nil, now: Date = Date()) -> MetadataSuggestion {
        let date = TextExtraction.dateString(from: text, now: now)
        let folder = classify(text: text, hint: hint)
        let total = TextExtraction.total(from: text)
        let merchant = TextExtraction.merchant(from: text)
        let meaningful = TextExtraction.firstMeaningfulLine(from: text)
        let title = buildTitle(folder: folder, date: date, total: total, merchant: merchant, meaningful: meaningful)
        let tags = buildTags(folder: folder, text: text, merchant: merchant, date: date, now: now)
        let summary = buildSummary(folder: folder, date: date, total: total, merchant: merchant, pageCount: pageCount)
        return MetadataSuggestion(title: title, folder: folder, tags: tags, summary: summary)
    }

    static func classify(text: String, hint: FolderKind?) -> FolderKind {
        let lower = text.lowercased()
        let rules: [(FolderKind, [String])] = [
            (.ids, ["passport", "driver license", "driver's license", "date of birth", "identification card", "id number", "expiration date"]),
            (.receipts, ["receipt", "subtotal", "cashier", "change due", "thank you for shopping", "total", "tax", "visa", "mastercard", "amount due"]),
            (.taxes, ["tax return", "1099", "w-2", "w2", "irs", "schedule c", "taxable income", "deduction", "form 1040"]),
            (.medical, ["patient", "diagnosis", "prescription", "clinic", "physician", "medical", "lab result", "insurance claim", "date of service"]),
            (.contracts, ["agreement", "contract", "lease", "landlord", "tenant", "hereby", "terms and conditions", "party", "parties", "signature"]),
            (.legal, ["court", "attorney", "lawsuit", "plaintiff", "defendant", "subpoena", "affidavit", "notice to appear", "case no"]),
            (.school, ["worksheet", "homework", "student", "teacher", "class", "grade", "quiz", "exam", "school", "answer the", "show your work"]),
            (.home, ["mortgage", "utility", "warranty", "property", "rent due", "hoa", "invoice", "statement"]),
        ]
        var best: (FolderKind, Int) = (.inbox, 0)
        for (folder, keywords) in rules {
            var score = 0
            for keyword in keywords where lower.contains(keyword) { score += 1 }
            if score > best.1 { best = (folder, score) }
        }
        if let hint, best.1 == 0 { return hint }
        if best.1 == 0 { return hint ?? .inbox }
        if let hint, hint == .receipts || hint == .ids, best.1 < 3 { return hint }
        return best.0
    }

    private static func buildTitle(folder: FolderKind, date: String?, total: String?, merchant: String?, meaningful: String?) -> String {
        var parts: [String] = []
        if let date { parts.append(date) }
        switch folder {
        case .receipts:
            if let merchant { parts.append(merchant) }
            parts.append("Receipt")
            if let total { parts.append("$\(total)") }
        default:
            if let merchant, folder == .ids || folder == .school {
                parts.append(merchant)
            } else if let meaningful {
                parts.append(meaningful)
            } else if let merchant {
                parts.append(merchant)
            } else {
                parts.append("Scanned page")
            }
        }
        let title = parts.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return String(title.prefix(64))
    }

    private static func buildTags(folder: FolderKind, text: String, merchant: String?, date: String?, now: Date) -> [String] {
        var tags: [String] = [folder.rawValue]
        let year = date.map { String($0.prefix(4)) } ?? String(Calendar.current.component(.year, from: now))
        if folder == .receipts, let merchant {
            let slug = merchant.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).first.map(String.init) ?? ""
            if slug.count >= 2 && slug != "receipt" { tags.append(slug) }
        }
        if tags.count < 3 { tags.append(year) }
        if folder == .school && text.lowercased().contains("worksheet") && tags.count < 3 { tags.append("worksheet") }
        var result: [String] = []
        for tag in tags where !tag.isEmpty && !result.contains(tag) {
            result.append(String(tag.prefix(18)))
        }
        return Array(result.prefix(3))
    }

    private static func buildSummary(folder: FolderKind, date: String?, total: String?, merchant: String?, pageCount: Int) -> String {
        if folder == .receipts {
            var sentence = "Receipt"
            if let merchant { sentence += " from \(merchant)" }
            if let total { sentence += " totaling $\(total)" }
            if let date { sentence += " dated \(date)" }
            return sentence + "."
        }
        let datePart = date ?? "today"
        let pageLabel = pageCount == 1 ? "1 page" : "\(pageCount) pages"
        return "\(pageLabel) \(folder.displayName.lowercased()) scan from \(datePart)."
    }
}
