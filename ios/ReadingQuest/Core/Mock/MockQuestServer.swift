import Foundation

/// An in-app fake of the backend: the same contract as the real API (docs/api.md),
/// with delays, failures and seed data controlled by `MockConfig`.
actor MockQuestServer: QuestAPI {
    private let config: MockConfig
    private let now: @Sendable () -> Date
    private let storage: MockStorage?
    private var books: [Book]
    /// Calls of the `fail` operations so far, for `failTimes` / `failAfter`.
    private var failingCalls = 0

    private static let failureText: [MockFailure: String] = [
        .network: "Нет соединения с сервером",
        .unavailable: "Сервер временно недоступен",
        .server: "Ошибка на сервере",
    ]

    init(config: MockConfig, now: @escaping @Sendable () -> Date, storage: MockStorage?) {
        self.config = config
        self.now = now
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
