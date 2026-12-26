import Foundation

/// An in-app fake of the backend: the same contract as the real API (docs/api.md),
/// with delays, failures and seed data controlled by `MockConfig`.
actor MockQuestServer: QuestAPI {
    private let config: MockConfig
    private let now: @Sendable () -> Date
    private let storage: MockStorage?
    private let newID: @Sendable () -> String
    private var books: [Book]
    /// Calls of the `fail` operations so far, for `failTimes` / `failAfter`.
    private var failingCalls = 0

    private static let failureText: [MockFailure: String] = [
        .network: "Нет соединения с сервером",
        .unavailable: "Сервер временно недоступен",
        .server: "Ошибка на сервере",
        .unauthorized: "Войди в аккаунт заново",
    ]

    init(
        config: MockConfig,
        now: @escaping @Sendable () -> Date,
        storage: MockStorage?,
        newID: @escaping @Sendable () -> String = { "book-\(UUID().uuidString.lowercased())" }
    ) {
        self.config = config
        self.now = now
        self.newID = newID
        self.storage = config.persist ? storage : nil
        books = Self.load(config: config, storage: self.storage, now: now())
        if self.storage?.load(scenario: config.scenario) == nil {
            Self.write(books, to: self.storage, scenario: config.scenario)
        }
    }

    func getSummary() async throws -> Summary {
        try await call(.getSummary) { summary() }
    }

    func loadExample() async throws -> Summary {
        try await call(.loadExample) {
            let today = now()
            books = Self.withXP(Scenario.demo.seedBooks(now: today, idPrefix: "example"), now: today)
            Self.write(books, to: storage, scenario: config.scenario)
            return summary()
        }
    }

    func listBooks(query: String?) async throws -> BookList {
        try await call(.listBooks) {
            let needle = query?.trimmingCharacters(in: .whitespaces).lowercased() ?? ""
            let items = Self.newestFirst(books).filter { book in
                needle.isEmpty || book.title.lowercased().contains(needle) || book.author.lowercased().contains(needle)
            }
            return BookList(items: items, total: books.count)
        }
    }

    func previewBook(_ book: NewBook) async throws -> BookPreview {
        try await call(.previewBook) {
            let draft = Self.clean(book).shelfBook(id: "preview")
            let reward = Rules.reward(before: books.map(\.shelfBook), adding: draft, now: now())
            return BookPreview(xp: reward.xp, newAuthor: reward.newAuthor)
        }
    }

    func addBook(_ book: NewBook) async throws -> AddBookResult {
        try await call(.addBook) {
            if let problem = Self.problem(in: book, today: LocalDate.string(from: now())) {
                throw APIError(code: .validation, message: problem)
            }
            let entry = Self.clean(book).shelfBook(id: newID())
            let reward = Rules.reward(before: books.map(\.shelfBook), adding: entry, now: now())
            let saved = Book(shelfBook: entry, xp: reward.xp)
            books.append(saved)
            Self.write(books, to: storage, scenario: config.scenario)
            return AddBookResult(book: saved, reward: reward)
        }
    }

    func deleteBook(id: String) async throws {
        try await call(.deleteBook) {
            guard books.contains(where: { $0.id == id }) else {
                throw APIError(code: .notFound, message: "Книга уже удалена")
            }
            books.removeAll { $0.id == id }
            Self.write(books, to: storage, scenario: config.scenario)
        }
    }

    func listAuthors() async throws -> [AuthorCard] {
        try await call(.listAuthors) { Rules.progress(of: books.map(\.shelfBook), now: now()).authors }
    }

    func listAchievements() async throws -> [Achievement] {
        try await call(.listAchievements) { Rules.progress(of: books.map(\.shelfBook), now: now()).achievements }
    }

    private func summary() -> Summary {
        let today = now()
        let progress = Rules.progress(of: books.map(\.shelfBook), now: today)
        return Summary(
            xp: progress.xp,
            level: progress.level,
            levelTitle: progress.levelTitle,
            xpIntoLevel: progress.xpIntoLevel,
            xpPerLevel: Rules.xpPerLevel,
            bookCount: progress.bookCount,
            authorCount: progress.authorCount,
            pages: progress.pages,
            genreCount: progress.genreCount,
            weekStreak: progress.weekStreak,
            recentWeeks: progress.recentWeeks,
            quests: progress.quests,
            recentBooks: Array(Self.newestFirst(books).prefix(3)),
            questsResetAt: LocalDate.nextWeekStart(LocalDate.string(from: today))
        )
    }

    // MARK: - Plumbing

    private func call<T>(_ operation: APIOperation, _ run: () throws -> T) async throws -> T {
        if config.latency > 0 {
            try await Task.sleep(for: .milliseconds(config.latency))
        }
        if config.fail.contains(operation), shouldFail() {
            throw APIError(
                code: APIError.Code(rawValue: config.failWith.rawValue) ?? .unavailable,
                message: Self.failureText[config.failWith] ?? ""
            )
        }
        return try run()
    }

    private func shouldFail() -> Bool {
        failingCalls += 1
        guard failingCalls > config.failAfter else { return false }
        guard let times = config.failTimes else { return true }
        return failingCalls <= config.failAfter + times
    }

    /// The first bad field, in the order of docs/api.md. An unknown genre cannot reach here: `Genre` is an enum.
    private static func problem(in book: NewBook, today: String) -> String? {
        if book.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Укажи название книги" }
        if book.author.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Укажи автора" }
        if !(1 ... 10000).contains(book.pages) { return "Страниц: от 1 до 10 000" }
        if !(1 ... 5).contains(book.rating) { return "Оценка: от 1 до 5" }
        if book.finishedAt.range(of: #"^\d{4}-\d{2}-\d{2}$"#, options: .regularExpression) == nil {
            return "Дата в формате ГГГГ-ММ-ДД"
        }
        if book.finishedAt > today { return "Дата не может быть в будущем" }
        return nil
    }

    /// Title and author trimmed, inner spaces of the author collapsed.
    private static func clean(_ book: NewBook) -> NewBook {
        var clean = book
        clean.title = book.title.trimmingCharacters(in: .whitespacesAndNewlines)
        clean.author = Rules.authorName(book.author)
        return clean
    }

    private static func write(_ books: [Book], to storage: MockStorage?, scenario: Scenario) {
        guard let storage, let data = try? JSONEncoder().encode(books) else { return }
        storage.save(data, scenario: scenario)
    }

    private static func load(config: MockConfig, storage: MockStorage?, now: Date) -> [Book] {
        if let data = storage?.load(scenario: config.scenario),
           let saved = try? JSONDecoder().decode([Book].self, from: data)
        {
            return saved
        }
        // A missing or broken saved shelf falls back to the scenario's seed.
        return withXP(config.scenario.seedBooks(now: now), now: now)
    }

    /// Gives each book the XP it would have brought when added in reading order.
    private static func withXP(_ shelf: [Rules.ShelfBook], now: Date) -> [Book] {
        let order = shelf.enumerated()
            .sorted { ($0.element.finishedAt, $0.offset) < ($1.element.finishedAt, $1.offset) }
        var xp: [String: Int] = [:]
        var before: [Rules.ShelfBook] = []
        for (_, book) in order {
            xp[book.id] = Rules.reward(before: before, adding: book, now: now).xp
            before.append(book)
        }
        return shelf.map { Book(shelfBook: $0, xp: xp[$0.id] ?? 0) }
    }

    private static func newestFirst(_ books: [Book]) -> [Book] {
        books.enumerated()
            .sorted { ($0.element.finishedAt, $0.offset) > ($1.element.finishedAt, $1.offset) }
            .map(\.element)
    }
}

private extension NewBook {
    func shelfBook(id: String) -> Rules.ShelfBook {
        Rules.ShelfBook(
            id: id, title: title, author: author, pages: pages, genre: genre, rating: rating, finishedAt: finishedAt
        )
    }
}

private extension Book {
    init(shelfBook book: Rules.ShelfBook, xp: Int) {
        self.init(
            id: book.id, title: book.title, author: book.author, pages: book.pages, genre: book.genre,
            rating: book.rating, finishedAt: book.finishedAt, xp: xp
        )
    }

    var shelfBook: Rules.ShelfBook {
        Rules.ShelfBook(
            id: id, title: title, author: author, pages: pages, genre: genre, rating: rating, finishedAt: finishedAt
        )
    }
}
