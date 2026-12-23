import Foundation

/// Local calendar dates as YYYY-MM-DD strings, the way the API contract keeps them.
/// Weeks start on Monday.
enum LocalDate {
    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    static func string(from date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 1970, parts.month ?? 1, parts.day ?? 1)
    }

    /// Strictly `YYYY-MM-DD`, a real day; anything else is nil.
    static func date(from string: String) -> Date? {
        let parts = string.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        let components = DateComponents(year: year, month: month, day: day)
        guard components.isValidDate(in: calendar) else { return nil }
        return calendar.date(from: components)
    }

    /// Calendar days from the day of `date` to the day `string` (negative if it has passed); nil if malformed.
    static func days(from date: Date, to string: String) -> Int? {
        guard let target = Self.date(from: string) else { return nil }
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: target).day
    }

    static func addingDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    /// Monday of the week that contains `date`.
    static func weekStart(_ date: String) -> String {
        guard let day = Self.date(from: date) else { return date }
        let weekday = calendar.component(.weekday, from: day) // 1 = Sunday
        return string(from: addingDays(-((weekday + 5) % 7), to: day))
    }

    static func addingWeeks(_ weeks: Int, to week: String) -> String {
        guard let day = date(from: week) else { return week }
        return string(from: addingDays(weeks * 7, to: day))
    }

    /// Monday after the week that contains `date`: when the weekly quests start over.
    static func nextWeekStart(_ date: String) -> String {
        addingWeeks(1, to: weekStart(date))
    }
}
