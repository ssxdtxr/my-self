import Foundation

/// Three forms of a Russian word for 1, 2–4 and 5+: книга, книги, книг.
struct PluralForms {
    let one: String
    let few: String
    let many: String

    init(_ one: String, _ few: String, _ many: String) {
        (self.one, self.few, self.many) = (one, few, many)
    }
}

/// Russian number and date formatting.
enum Format {
    static let nbsp = "\u{00A0}"

    /// plural(5, PluralForms("книга", "книги", "книг")) → "книг"
    static func plural(_ count: Int, _ forms: PluralForms) -> String {
        let value = abs(count)
        let mod10 = value % 10
        let mod100 = value % 100
        if mod10 == 1, mod100 != 11 { return forms.one }
        if (2 ... 4).contains(mod10), !(12 ... 14).contains(mod100) { return forms.few }
        return forms.many
    }

    /// 1758 → "1 758" (non-breaking space).
    static func number(_ value: Int) -> String {
        let digits = String(abs(value))
        var groups: [Substring] = []
        var end = digits.endIndex
        while end > digits.startIndex {
            let start = digits.index(end, offsetBy: -3, limitedBy: digits.startIndex) ?? digits.startIndex
            groups.insert(digits[start ..< end], at: 0)
            end = start
        }
        return (value < 0 ? "-" : "") + groups.joined(separator: nbsp)
    }

    /// 3120 → "3,1k"; below a thousand as is.
    static func compact(_ value: Int) -> String {
        guard value >= 1000 else { return String(value) }
        let tenths = value / 100
        let whole = tenths / 10
        let fraction = tenths % 10
        return fraction == 0 ? "\(whole)k" : "\(whole),\(fraction)k"
    }

    private static let russian = Locale(identifier: "ru_RU")

    private static func formatter(_ template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = russian
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = template
        return formatter
    }

    /// "Среда, 16 декабря"
    static func today(_ date: Date) -> String {
        let text = formatter("EEEE, d MMMM").string(from: date)
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    /// "2026-10-26" → "26.10"
    static func dayMonth(_ iso: String) -> String {
        guard let date = LocalDate.date(from: iso) else { return iso }
        return formatter("d.MM").string(from: date)
    }

    /// "2026-10-26" → "26 октября"
    static func dayMonthLong(_ iso: String) -> String {
        guard let date = LocalDate.date(from: iso) else { return iso }
        return formatter("d MMMM").string(from: date)
    }

    /// "2026-12-15" → "15 дек."
    static func dayMonthShort(_ iso: String) -> String {
        guard let date = LocalDate.date(from: iso) else { return iso }
        return formatter("d MMM").string(from: date)
    }
}
