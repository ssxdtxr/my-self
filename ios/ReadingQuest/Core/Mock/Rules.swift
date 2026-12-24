import Foundation

/// Game rules: XP, levels, quests, streaks, rarity, achievements (docs/game-rules.md). They belong to the server;
/// the UI only shows what the API returns. `MockSummaryParityTests` pins their results to reference summaries.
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
        /// Most books first, then by name.
        var authors: [AuthorCard]
        var achievements: [Achievement]
        var quests: [Quest]
        var weekStreak: Int
        var recentWeeks: [WeekMark]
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
            weekQuests(books: byWeek[week] ?? [], newAuthors: firstWeek.values.filter { $0 == week }.count)
        }

        let questXP = byWeek.keys.reduce(0) { sum, week in
            sum + quests(for: week).filter(\.done).reduce(0) { $0 + $1.reward }
        }
        let xp = sorted.reduce(0) { $0 + bookXP(pages: $1.pages, rating: $1.rating) } + firstWeek.count * newAuthorBonus
            + questXP

        let thisWeek = LocalDate.weekStart(LocalDate.string(from: now))
        let weekStreak = streak(activeWeeks: Set(byWeek.keys), thisWeek: thisWeek)

        let level = xp / xpPerLevel + 1
        let authors = authorCards(sorted)
        let stats = ShelfStats(
            books: sorted.count, authors: firstWeek.count, maxPerAuthor: authors.first?.count ?? 0,
            pages: sorted.reduce(0) { $0 + $1.pages }, genres: Set(sorted.map(\.genre)).count,
            longest: sorted.map(\.pages).max() ?? 0, weekStreak: weekStreak
        )
        return Progress(
            xp: xp,
            level: level,
            levelTitle: levelTitles[min(level, levelTitles.count) - 1],
            xpIntoLevel: xp % xpPerLevel,
            bookCount: sorted.count,
            pages: stats.pages,
            genreCount: stats.genres,
            authorCount: firstWeek.count,
            authorKeys: Set(firstWeek.keys),
            authors: authors,
            achievements: achievements(stats),
            quests: quests(for: thisWeek),
            weekStreak: weekStreak,
            recentWeeks: (0 ..< 8).map { index in
                let week = LocalDate.addingWeeks(index - 7, to: thisWeek)
                return WeekMark(week: week, active: byWeek[week] != nil)
            }
        )
    }

    private static func weekQuests(books: [ShelfBook], newAuthors: Int) -> [Quest] {
        questRules.map { rule in
            let current = rule.measure(books, newAuthors)
            return Quest(
                id: rule.id, title: rule.title, goal: rule.goal, current: current, reward: rule.reward,
                done: current >= rule.goal
            )
        }
    }

    /// Weeks in a row with a book, counting back from this week (or the last one if this week is still empty).
    private static func streak(activeWeeks: Set<String>, thisWeek: String) -> Int {
        var cursor = activeWeeks.contains(thisWeek) ? thisWeek : LocalDate.addingWeeks(-1, to: thisWeek)
        var count = 0
        while activeWeeks.contains(cursor) {
            count += 1
            cursor = LocalDate.addingWeeks(-1, to: cursor)
        }
        return count
    }

    /// Author cards, most books first, then by name.
    private static func authorCards(_ books: [ShelfBook]) -> [AuthorCard] {
        var names: [String: String] = [:]
        var counts: [String: Int] = [:]
        for book in books {
            let key = authorKey(book.author)
            if names[key] == nil { names[key] = authorName(book.author) }
            counts[key, default: 0] += 1
        }
        return counts
            .map { key, count in AuthorCard(
                key: key,
                name: names[key] ?? key,
                count: count,
                rarity: rarity(count: count)
            ) }
            .sorted { left, right in
                left.count != right.count
                    ? left.count > right.count
                    : left.name.compare(right.name, locale: Locale(identifier: "ru_RU")) == .orderedAscending
            }
    }

    /// What the reader earns by adding `added` to `before`.
    static func reward(before: [ShelfBook], adding added: ShelfBook, now: Date) -> Reward {
        let old = progress(of: before, now: now)
        let new = progress(of: before + [added], now: now)
        let had = Set(old.achievements.filter(\.unlocked).map(\.id))
        return Reward(
            xp: new.xp - old.xp,
            levelUp: new.level > old.level ? LevelUp(level: new.level, title: new.levelTitle) : nil,
            newAuthor: !old.authorKeys.contains(authorKey(added.author)),
            unlocked: new.achievements.filter { $0.unlocked && !had.contains($0.id) }.map(\.name)
        )
    }

    // MARK: - Rarity

    private struct RarityStep {
        var min: Int
        var name: String
        var tone: RarityTone
    }

    private static let rarities = [
        RarityStep(min: 5, name: "Легендарная", tone: .legendary),
        RarityStep(min: 3, name: "Эпическая", tone: .epic),
        RarityStep(min: 2, name: "Редкая", tone: .rare),
        RarityStep(min: 1, name: "Обычная", tone: .common),
    ]

    /// An author card upgrades at 2, 3 and 5 books.
    static func rarity(count: Int) -> Rarity {
        let current = rarities.first { count >= $0.min } ?? RarityStep(min: 1, name: "Обычная", tone: .common)
        let next = rarities.reversed().first { $0.min > count }
        return Rarity(
            name: current.name,
            tone: current.tone,
            toNext: next.map { $0.min - count } ?? 0,
            nextName: next?.name,
            progress: next.map { Double(count) / Double($0.min) } ?? 1
        )
    }

    // MARK: - Achievements

    private struct ShelfStats {
        var books: Int
        var authors: Int
        var maxPerAuthor: Int
        var pages: Int
        var genres: Int
        var longest: Int
        var weekStreak: Int
    }

    private static func achievements(_ stats: ShelfStats) -> [Achievement] {
        func rule(
            _ id: AchievementID,
            _ name: String,
            _ description: String,
            _ current: Int,
            _ goal: Int
        ) -> Achievement {
            Achievement(
                id: id, name: name, description: description, current: current, goal: goal, unlocked: current >= goal
            )
        }
        return [
            rule(.first, "Первая страница", "Добавь первую книгу", stats.books, 1),
            rule(.worm, "Книжный червь", "Прочитай 10 книг", stats.books, 10),
            rule(.collector, "Коллекционер", "Собери 5 авторов", stats.authors, 5),
            rule(.loyal, "Верный читатель", "3 книги одного автора", stats.maxPerAuthor, 3),
            rule(.marathon, "Марафонец", "3 000 страниц всего", stats.pages, 3000),
            rule(.omnivore, "Всеядный", "Книги 4 разных жанров", stats.genres, 4),
            rule(.heavy, "Тяжеловес", "Книга от 600 страниц", stats.longest >= 600 ? 1 : 0, 1),
            rule(.streak, "Без пропусков", "4 недели подряд с книгой", stats.weekStreak, 4),
            rule(.legend, "Легенда полки", "5 книг одного автора", stats.maxPerAuthor, 5),
        ]
    }
}
