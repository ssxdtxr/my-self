import Foundation

/// Everything the home screen shows for a summary, as ready texts and VoiceOver phrases.
/// No game rules here: numbers come from the server, this only formats them.
struct HomeContent: Equatable {
    struct Level: Equatable {
        var number: Int
        var caption: String
        var title: String
        var totalXP: String
        var progress: String
        var remaining: String
        var nextLevel: Int
        var fraction: Double
        var accessibilityLabel: String
    }

    struct Stat: Equatable, Identifiable {
        var id: String { label }
        var value: String
        var label: String
        var accessibilityLabel: String
    }

    struct Week: Equatable, Identifiable {
        var id: String
        var caption: String
        var active: Bool
        var isCurrent: Bool
        var accessibilityLabel: String
    }

    struct Streak: Equatable {
        var count: String
        var unit: String
        var thisWeekCounted: Bool
        var status: String
        var weeks: [Week]
        var accessibilityLabel: String
    }

    struct QuestRow: Equatable, Identifiable {
        var id: QuestID
        var icon: QuestIcon
        var title: String
        var fraction: Double
        var reward: String
        var status: String
        var accessibilityLabel: String
    }

    struct BookRow: Equatable, Identifiable {
        var id: String
        var title: String
        var author: String
        var genre: Genre
        var initial: String
        var xp: String
        var accessibilityLabel: String
    }

    /// A card in place of missing data: what happened and what to do.
    struct Notice: Equatable {
        var title: String
        var message: String
        var action: String?
        var secondaryAction: String?
        var hint: String?
    }

    var today: String
    var level: Level
    var stats: [Stat]
    var streak: Streak
    var quests: [QuestRow]
    var recentBooks: [BookRow]
    /// No books yet: shown in place of the counters and the streak.
    var start: Notice?
    /// Books, but no week streak: shown in place of the streak card.
    var streakLost: Notice?
    /// Every weekly quest is done: shown above the quests.
    var questsDone: Notice?
}

/// The alert when the example did not load.
enum ExampleErrorContent {
    static let title = "Не удалось загрузить пример"
}

/// The full-screen load error: texts by error code.
struct HomeErrorContent: Equatable {
    var title = "Не удалось загрузить прогресс"
    var message: String
    var hint = "Книги и опыт никуда не делись — они хранятся на сервере."

    init(error: APIError) {
        message = switch error.code {
        case .network: "Нет связи. Проверь интернет."
        case .unauthorized: error.message
        default: "Сервер не ответил. Попробуй ещё раз."
        }
    }

    /// The same reasons under another heading (the shelf's «Не удалось открыть полку»).
    init(error: APIError, title: String, hint: String) {
        self.init(error: error)
        self.title = title
        self.hint = hint
    }

    var announcement: String { "\(title). \(message)" }
}

extension HomeContent {
    /// The banner after a failed pull-to-refresh.
    static let refreshFailed = "Не удалось обновить прогресс. Показаны последние данные."

    init(summary: Summary, today: Date) {
        self.today = Format.today(today)
        level = Self.level(summary)
        stats = Self.stats(summary)
        streak = Self.streak(summary)
        quests = summary.quests.map(Self.quest)
        recentBooks = summary.recentBooks.map(Self.book)
        start = summary.bookCount == 0 ? Self.startNotice : nil
        streakLost = summary.bookCount > 0 && summary.weekStreak == 0 ? Self.streakLostNotice : nil
        questsDone = !summary.quests.isEmpty && summary.quests.allSatisfy(\.done)
            ? Self.questsDoneNotice(resetAt: summary.questsResetAt, today: today)
            : nil
    }

    private static let startNotice = Notice(
        title: "Начни свой квест",
        message: "Добавь прочитанную книгу — получишь опыт, карточку автора и первое достижение. "
            + "Чем больше книг и авторов, тем выше уровень.",
        action: "Добавить книгу",
        secondaryAction: "Пример",
        hint: "Первая книга сразу даёт медаль «Первая страница» и карточку автора."
    )

    private static let streakLostNotice = Notice(
        title: "Серия погасла",
        message: "На этой неделе ещё нет книг. Одна книга до воскресенья — и огонь загорится снова.",
        action: "Зажечь снова"
    )

    private static func questsDoneNotice(resetAt: String, today: Date) -> Notice {
        // 0 or less: the summary was fetched before the reset and is shown on the reset day itself.
        let days = LocalDate.days(from: today, to: resetAt) ?? 0
        let when = switch days {
        case ...0: "сегодня"
        case 1: "завтра"
        default: "через \(days) \(Format.plural(days, PluralForms("день", "дня", "дней")))"
        }
        return Notice(
            title: "Все квесты недели выполнены",
            message: "Новые появятся \(when), в понедельник. А опыт за книги идёт как обычно."
        )
    }

    private static func level(_ summary: Summary) -> Level {
        let next = summary.level + 1
        let left = summary.xpPerLevel - summary.xpIntoLevel
        let total = Format.number(summary.xp)
        return Level(
            number: summary.level,
            caption: "Уровень \(summary.level)",
            title: summary.levelTitle,
            totalXP: total,
            progress: "\(summary.xpIntoLevel) / \(summary.xpPerLevel) XP",
            remaining: "ещё \(left) до уровня \(next)",
            nextLevel: next,
            fraction: min(1, Double(summary.xpIntoLevel) / Double(max(summary.xpPerLevel, 1))),
            accessibilityLabel: "Уровень \(summary.level), \(summary.levelTitle). \(total) опыта. "
                + "До уровня \(next) осталось \(left)"
        )
    }

    private static func stats(_ summary: Summary) -> [Stat] {
        let books = Format.plural(summary.bookCount, PluralForms("книга", "книги", "книг"))
        let authors = Format.plural(summary.authorCount, PluralForms("автор", "автора", "авторов"))
        let pageForms = PluralForms("страница", "страницы", "страниц")
        // "3,1k" reads as "3,1 тысячи", so the word agrees with the thousands: always "страниц".
        let pagesShort = summary.pages >= 1000 ? "страниц" : Format.plural(summary.pages, pageForms)
        return [
            Stat(value: "\(summary.bookCount)", label: books, accessibilityLabel: "\(summary.bookCount) \(books)"),
            Stat(
                value: "\(summary.authorCount)",
                label: authors,
                accessibilityLabel: "\(summary.authorCount) \(authors)"
            ),
            Stat(
                value: Format.compact(summary.pages),
                label: pagesShort,
                accessibilityLabel: "\(Format.number(summary.pages)) \(Format.plural(summary.pages, pageForms))"
            ),
        ]
    }

    private static func streak(_ summary: Summary) -> Streak {
        let counted = summary.recentWeeks.last?.active ?? false
        let unit = "\(Format.plural(summary.weekStreak, PluralForms("неделя", "недели", "недель"))) подряд"
        let status = counted ? "Эта неделя засчитана" : "Прочитай книгу до воскресенья"
        let weeks = summary.recentWeeks.enumerated().map { index, mark in
            let current = index == summary.recentWeeks.count - 1
            let name = current ? "Эта неделя" : "Неделя с \(Format.dayMonthLong(mark.week))"
            return Week(
                id: mark.week,
                caption: current ? "сейчас" : Format.dayMonth(mark.week),
                active: mark.active,
                isCurrent: current,
                accessibilityLabel: "\(name): \(mark.active ? "есть книга" : "нет книг")"
            )
        }
        return Streak(
            count: "\(summary.weekStreak)", unit: unit, thisWeekCounted: counted, status: status, weeks: weeks,
            accessibilityLabel: "\(summary.weekStreak) \(unit). \(status)"
        )
    }

    private static func quest(_ quest: Quest) -> QuestRow {
        let shown = min(quest.current, quest.goal)
        let status = quest.done ? "готово" : "\(shown) / \(quest.goal)"
        let spoken = quest.done ? "готово" : "\(shown) из \(quest.goal)"
        let icon: QuestIcon = switch (quest.done, quest.id) {
        case (true, _): .check
        case (false, .twoBooks): .pages
        case (false, .newAuthor): .newAuthor
        case (false, .fiveStars): .starFilled
        }
        return QuestRow(
            id: quest.id,
            icon: icon,
            title: quest.title,
            fraction: Double(shown) / Double(max(quest.goal, 1)),
            reward: "+\(quest.reward)",
            status: status,
            accessibilityLabel: "\(quest.title): \(spoken), награда \(quest.reward) опыта"
        )
    }

    private static func book(_ book: Book) -> BookRow {
        let title = book.title.trimmingCharacters(in: .whitespaces)
        return BookRow(
            id: book.id,
            title: title,
            author: book.author,
            genre: book.genre,
            initial: title.prefix(1).uppercased(),
            xp: "+\(book.xp)",
            accessibilityLabel: "\(title), \(book.author), +\(book.xp) опыта"
        )
    }
}
