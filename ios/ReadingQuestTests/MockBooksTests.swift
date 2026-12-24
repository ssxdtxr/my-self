@testable import ReadingQuest
import XCTest

/// Cases ported from the web mock's `server.test.ts` and `rules.test.ts` (git history before de47067).
final class MockBooksTests: XCTestCase {
    private let dune = NewBook(
        title: " Дюна ", author: "Фрэнк  Герберт", pages: 688, genre: .fiction, rating: 4, finishedAt: "2026-12-15"
    )

    func testEmptyScenarioHasNothingToShow() async throws {
        let server = testServer(scenario: .empty)
        let list = try await server.listBooks(query: nil)
        XCTAssertEqual(list, BookList(items: [], total: 0))
        let authors = try await server.listAuthors()
        XCTAssertEqual(authors, [])
    }

    func testLegendScenarioUnlocksEveryAchievement() async throws {
        let list = try await testServer(scenario: .legend).listAchievements()
        XCTAssertEqual(
            list.map(\.id),
            [.first, .worm, .collector, .loyal, .marathon, .omnivore, .heavy, .streak, .legend]
        )
        XCTAssertTrue(list.allSatisfy(\.unlocked))
    }

    func testAnEmptyShelfHasEveryAchievementLocked() async throws {
        let list = try await testServer(scenario: .empty).listAchievements()
        XCTAssertEqual(list.count, 9)
        XCTAssertTrue(list.allSatisfy { !$0.unlocked })
        XCTAssertEqual(list.first, Achievement(
            id: .first, name: "Первая страница", description: "Добавь первую книгу", current: 0, goal: 1,
            unlocked: false
        ))
    }

    func testListsBooksNewestFirstAndSearchesTitleAndAuthor() async throws {
        let server = testServer()
        let all = try await server.listBooks(query: nil)
        XCTAssertEqual(all.items.first?.title, "Мастер и Маргарита")
        XCTAssertEqual(all.total, 9)
        let lem = try await server.listBooks(query: " ЛЕМ ")
        XCTAssertEqual(lem.items.map(\.title), ["Непобедимый", "Солярис"])
        XCTAssertEqual(lem.total, 9, "total ignores the query")
    }

    func testASeededBookCarriesTheRewardItBrought() async throws {
        let solaris = try await testServer().listBooks(query: "Солярис").items.first
        // 50 + 240/8 + 10 for five stars + 40 new author + quests: new author 80, five stars 30.
        XCTAssertEqual(solaris?.xp, 50 + 30 + 10 + 40 + 80 + 30)
    }

    func testAddsABookTrimmedWithTheRewardOfThePreview() async throws {
        let server = testServer()
        let preview = try await server.previewBook(dune)
        let unchanged = try await server.listBooks(query: nil)
        XCTAssertEqual(unchanged.total, 9, "a preview changes nothing")
        let result = try await server.addBook(dune)
        XCTAssertEqual(result.book.id, "new")
        XCTAssertEqual(result.book.title, "Дюна")
        XCTAssertEqual(result.book.author, "Фрэнк Герберт")
        XCTAssertTrue(result.reward.newAuthor)
        XCTAssertEqual(preview, BookPreview(xp: result.reward.xp, newAuthor: true))
        XCTAssertEqual(result.book.xp, result.reward.xp)
        XCTAssertGreaterThanOrEqual(result.reward.xp - Rules.bookXP(pages: 688, rating: 4), Rules.newAuthorBonus)
        let summary = try await server.getSummary()
        XCTAssertEqual(summary.bookCount, 10)
        XCTAssertTrue(summary.recentBooks.contains(result.book))
    }

    func testCrossingALevelGivesTheNewLevelAndTitle() async throws {
        // Demo: 1758 XP, 242 to level 6. Dune: 136 + 40 new author + 120 for the second book this week.
        let reward = try await testServer().addBook(dune).reward
        XCTAssertEqual(reward.xp, 296)
        XCTAssertEqual(reward.levelUp, LevelUp(level: 6, title: "Мудрец"))
        XCTAssertEqual(reward.unlocked, ["Книжный червь"], "the tenth book")
    }

    func testTheFirstBookUnlocksTheFirstAchievement() async throws {
        let reward = try await testServer(scenario: .empty).addBook(dune).reward
        XCTAssertNil(reward.levelUp)
        XCTAssertEqual(reward.unlocked, ["Первая страница", "Тяжеловес"], "688 pages")
        XCTAssertEqual(reward.xp, 136 + 40 + 80)
    }

    func testAnAuthorAlreadyReadIsNotNew() async throws {
        let lem = NewBook(
            title: "Эдем",
            author: "  станислав   лем",
            pages: 80,
            genre: .fiction,
            rating: 3,
            finishedAt: "2026-12-16"
        )
        let preview = try await testServer().previewBook(lem)
        XCTAssertFalse(preview.newAuthor)
    }

    func testRejectsInvalidFieldsInOrder() async {
        let cases: [(NewBook, String)] = [
            (changed { $0.title = "  " }, "Укажи название книги"),
            (changed { $0.author = " " }, "Укажи автора"),
            (changed { $0.pages = 0 }, "Страниц: от 1 до 10 000"),
            (changed { $0.pages = 10001 }, "Страниц: от 1 до 10 000"),
            (changed { $0.rating = 6 }, "Оценка: от 1 до 5"),
            (changed { $0.finishedAt = "15.12.2026" }, "Дата в формате ГГГГ-ММ-ДД"),
            (changed { $0.finishedAt = "2027-01-01" }, "Дата не может быть в будущем"),
            (changed { $0.title = ""; $0.finishedAt = "2027-01-01" }, "Укажи название книги"),
        ]
        for (book, message) in cases {
            await assertError(.validation, message) { _ = try await testServer().addBook(book) }
        }
    }

    func testDeletesABookAndASecondDeleteIsNotFound() async throws {
        let server = testServer()
        try await server.deleteBook(id: "demo-1")
        let list = try await server.listBooks(query: nil)
        XCTAssertEqual(list.total, 8)
        await assertError(.notFound, "Книга уже удалена") { try await server.deleteBook(id: "demo-1") }
    }

    func testAnAddedBookSurvivesARestartWithPersist() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let storage = FileMockStorage(directory: dir)
        let config = MockConfig(scenario: .empty, latency: 0, fail: [], failWith: .unavailable, persist: true)
        _ = try await MockQuestServer(config: config, now: { testNow }, storage: storage).addBook(dune)
        let again = try await MockQuestServer(config: config, now: { testNow }, storage: storage).listBooks(query: nil)
        XCTAssertEqual(again.items.map(\.title), ["Дюна"])
    }

    func testAuthorsMostBooksFirstThenByName() async throws {
        let authors = try await testServer(scenario: .legend).listAuthors()
        XCTAssertFalse(authors.isEmpty)
        for (left, right) in zip(authors, authors.dropFirst()) {
            XCTAssertTrue(left.count > right.count || (left.count == right.count && left.name <= right.name))
        }
        XCTAssertEqual(authors.first?.rarity.tone, .legendary)
    }

    func testFailsTheConfiguredOperationsOnly() async throws {
        let server = testServer(fail: [.addBook], failWith: .network)
        await assertError(.network, "Нет соединения с сервером") { _ = try await server.addBook(self.dune) }
        let list = try await server.listBooks(query: nil)
        XCTAssertEqual(list.total, 9)
    }

    func testRarityUpgradesAtTwoThreeAndFiveBooks() {
        XCTAssertEqual(Rules.rarity(count: 1), Rarity(
            name: "Обычная",
            tone: .common,
            toNext: 1,
            nextName: "Редкая",
            progress: 0.5
        ))
        XCTAssertEqual(Rules.rarity(count: 2).name, "Редкая")
        XCTAssertEqual(Rules.rarity(count: 3), Rarity(
            name: "Эпическая",
            tone: .epic,
            toNext: 2,
            nextName: "Легендарная",
            progress: 0.6
        ))
        XCTAssertEqual(Rules.rarity(count: 5), Rarity(
            name: "Легендарная",
            tone: .legendary,
            toNext: 0,
            nextName: nil,
            progress: 1
        ))
    }

    func testNewShapesUseTheContractJSON() throws {
        let rarity = #"{"name":"Редкая","tone":"rare","toNext":1,"nextName":"Эпическая","progress":0.6666}"#
        let json = #"{"key":"лем","name":"Станислав Лем","count":2,"rarity":\#(rarity)}"#
        let card = try JSONDecoder().decode(AuthorCard.self, from: Data(json.utf8))
        XCTAssertEqual(card.rarity.tone, .rare)
        let reward = try JSONDecoder().decode(
            Reward.self,
            from: Data(#"{"xp":10,"levelUp":null,"newAuthor":false,"unlocked":[]}"#.utf8)
        )
        XCTAssertNil(reward.levelUp)
    }

    // MARK: - Helpers

    private func changed(_ change: (inout NewBook) -> Void) -> NewBook {
        var book = dune
        change(&book)
        return book
    }

    private func assertError(
        _ code: APIError.Code, _ message: String, file: StaticString = #filePath, line: UInt = #line,
        _ run: () async throws -> Void
    ) async {
        do {
            try await run()
            XCTFail("ожидалась ошибка \(message)", file: file, line: line)
        } catch let error as APIError {
            XCTAssertEqual(error, APIError(code: code, message: message), file: file, line: line)
        } catch {
            XCTFail("неожиданная ошибка \(error)", file: file, line: line)
        }
    }
}
