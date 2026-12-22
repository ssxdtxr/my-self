import Foundation

/// Game rules: XP, levels, quests, streaks, rarity, achievements (docs/game-rules.md). A port of
/// `src/shared/api/mock/engine/rules.ts`; they belong to the server, the UI only shows what the API returns.
/// Parity with the web is checked against fixtures exported from the web mock.
enum Rules {
    static let xpPerLevel = 400
    static let newAuthorBonus = 40
    static let levelTitles = ["Новичок", "Книгочей", "Библиофил", "Хранитель полок", "Архивариус", "Мудрец", "Легенда"]

    /// A book as the rules see it: the stored `xp` is their output, not their input.
    struct ShelfBook: Equatable, Sendable {
        var id: String
        var title: String
        var author: String
        var pages: Int
        var genre: Genre
        var rating: Int
        var finishedAt: String
    }

    struct Progress: Equatable {
        var xp: Int
        var level: Int
        var levelTitle: String
        var xpIntoLevel: Int
        var bookCount: Int
        var pages: Int
        var genreCount: Int
        var authorCount: Int
        var authorKeys: Set<String>
        var quests: [Quest]
        var weekStreak: Int
        var recentWeeks: [WeekMark]
    }

    struct Reward: Equatable {
        var xp: Int
        var newAuthor: Bool
    }

    static func bookXP(pages: Int, rating: Int) -> Int {
        50 + Int((Double(pages) / 8).rounded()) + (rating == 5 ? 10 : 0)
    }

    static func authorName(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func authorKey(_ name: String) -> String {
        authorName(name).lowercased()
    }

    private struct QuestRule: Sendable {
        var id: QuestID
        var title: String
        var goal: Int
        var reward: Int
        var measure: @Sendable (_ weekBooks: [ShelfBook], _ newAuthorsThisWeek: Int) -> Int
    }

    private static let questRules = [
        QuestRule(id: .twoBooks, title: "Прочитай 2 книги за неделю", goal: 2, reward: 120) { books, _ in books.count },
        QuestRule(id: .newAuthor, title: "Открой нового автора", goal: 1, reward: 80) { _, fresh in fresh },
        QuestRule(id: .fiveStars, title: "Поставь книге 5 звёзд", goal: 1, reward: 30) { books, _ in
            books.filter { $0.rating == 5 }.count
        },
    ]

    static func progress(of books: [ShelfBook], now: Date) -> Progress {
        let sorted = books.enumerated()
            .sorted { ($0.element.finishedAt, $0.offset) < ($1.element.finishedAt, $1.offset) }
            .map(\.element)

        // Authors and the week each was first read.
        var firstWeek: [String: String] = [:]
        for book in sorted where firstWeek[authorKey(book.author)] == nil {
            firstWeek[authorKey(book.author)] = LocalDate.weekStart(book.finishedAt)
        }

        let byWeek = Dictionary(grouping: sorted) { LocalDate.weekStart($0.finishedAt) }
        func quests(for week: String) -> [Quest] {
            let weekBooks = byWeek[week] ?? []
            let fresh = firstWeek.values.filter { $0 == week }.count
            return questRules.map { rule in
                let current = rule.measure(weekBooks, fresh)
                return Quest(
                    id: rule.id, title: rule.title, goal: rule.goal, current: current, reward: rule.reward,
                    done: current >= rule.goal
                )
            }
        }

        var xp = sorted.reduce(0) { $0 + bookXP(pages: $1.pages, rating: $1.rating) } + firstWeek.count * newAuthorBonus
        for week in byWeek.keys {
            xp += quests(for: week).filter(\.done).reduce(0) { $0 + $1.reward }
        }

        let thisWeek = LocalDate.weekStart(LocalDate.string(from: now))
        var cursor = byWeek[thisWeek] == nil ? LocalDate.addingWeeks(-1, to: thisWeek) : thisWeek
        var weekStreak = 0
        while byWeek[cursor] != nil {
            weekStreak += 1
            cursor = LocalDate.addingWeeks(-1, to: cursor)
        }
        let recentWeeks = (0 ..< 8).map { index in
            let week = LocalDate.addingWeeks(index - 7, to: thisWeek)
            return WeekMark(week: week, active: byWeek[week] != nil)
        }

        let level = xp / xpPerLevel + 1
        return Progress(
            xp: xp,
            level: level,
            levelTitle: levelTitles[min(level, levelTitles.count) - 1],
            xpIntoLevel: xp % xpPerLevel,
            bookCount: sorted.count,
            pages: sorted.reduce(0) { $0 + $1.pages },
            genreCount: Set(sorted.map(\.genre)).count,
            authorCount: firstWeek.count,
            authorKeys: Set(firstWeek.keys),
            quests: quests(for: thisWeek),
            weekStreak: weekStreak,
            recentWeeks: recentWeeks
        )
    }

    /// What the reader earns by adding `added` to `before`.
    static func reward(before: [ShelfBook], adding added: ShelfBook, now: Date) -> Reward {
        let old = progress(of: before, now: now)
        let new = progress(of: before + [added], now: now)
        return Reward(xp: new.xp - old.xp, newAuthor: !old.authorKeys.contains(authorKey(added.author)))
    }
}
