@testable import ReadingQuest
import XCTest

final class ShelfSearchTests: XCTestCase {
    @MainActor
    private func loadedModel(_ clock: ManualSleeper, api: any QuestAPI = testServer()) async -> ShelfModel {
        let model = ShelfModel(api: api, sleep: { await clock.sleep($0) })
        await model.load()
        return model
    }

    @MainActor
    func testFindsByAuthorAfterThePause() async throws {
        let clock = ManualSleeper()
        let model = await loadedModel(clock)
        let summary = model.content?.summary
        model.query = "лем"
        await settle()
        XCTAssertNil(model.found, "nothing before the pause")
        await clock.release()
        await eventually { model.found != nil }
        let found = try XCTUnwrap(model.found)
        XCTAssertEqual(found.rows.map(\.title), ["Непобедимый", "Солярис"])
        XCTAssertEqual(found.foundLine, "Найдено 2 из 9 · ищет по названию и автору")
        XCTAssertEqual(model.content?.summary, summary, "the header counts the whole shelf")
        XCTAssertEqual(ShelfModel.searchDelay, .milliseconds(300))
    }

    @MainActor
    func testQuickTypingAsksOnceForTheLastText() async {
        let api = HeldListAPI()
        let clock = ManualSleeper()
        let model = ShelfModel(api: api, sleep: { await clock.sleep($0) })
        async let loading: Void = model.load() // the load waits for its answer
        await api.answerAll()
        await loading
        model.query = "л"
        model.query = "ле"
        model.query = "лем"
        await clock.waitForPending(3)
        await clock.release()
        await eventually { await api.queries.count == 2 }
        await settle()
        let queries = await api.queries
        XCTAssertEqual(queries, [nil, "лем"])
    }

    @MainActor
    func testALateAnswerForAnOldTextIsDropped() async {
        let api = HeldListAPI()
        let clock = ManualSleeper()
        let model = ShelfModel(api: api, sleep: { await clock.sleep($0) })
        async let loading: Void = model.load()
        await api.answerAll()
        await loading
        model.query = "лем"
        await clock.release()
        await eventually { await api.waiting == 1 }
        model.query = "стругацкие"
        await clock.release()
        await eventually { await api.waiting == 2 }
        await api.answerLast() // «стругацкие» first
        await eventually { model.found != nil }
        await api.answerAll() // «лем» comes late
        await settle()
        XCTAssertEqual(model.found?.rows.count, 3, "only the Strugatskys")
    }

    @MainActor
    func testClearingShowsTheWholeShelfAgain() async {
        let clock = ManualSleeper()
        let model = await loadedModel(clock)
        model.query = "лем"
        await clock.release()
        await eventually { model.found != nil }
        model.query = "  "
        XCTAssertNil(model.found)
        XCTAssertEqual(model.content?.rows.count, 9)
    }

    @MainActor
    func testNothingFound() async throws {
        let clock = ManualSleeper()
        let model = await loadedModel(clock)
        model.query = "дюна"
        await clock.release()
        await eventually { model.found != nil }
        XCTAssertEqual(model.found?.isEmpty, true)
        let empty = ShelfEmptySearch(query: " дюна ")
        XCTAssertEqual(empty.title, "Ничего не нашлось")
        XCTAssertEqual(
            empty.message, "На полке нет книг по запросу «дюна». Если ты её прочитал, добавь сразу с этим названием."
        )
        XCTAssertEqual(empty.bookTitle, "дюна")
        XCTAssertEqual(empty.hint, "Поиск идёт по названию и по автору, регистр не важен.")
    }

    @MainActor
    func testTheFormCanStartWithATitle() {
        let model = AddBookModel(api: testServer(), now: { testNow }, title: "дюна", sleep: { _ in })
        XCTAssertEqual(model.title, "дюна")
        XCTAssertFalse(model.isChanged, "the title came from the search, the reader typed nothing yet")
        model.title = "Дюна"
        XCTAssertTrue(model.isChanged)
    }
}

/// `listBooks` over the demo shelf; each answer waits until the test lets it go.
actor HeldListAPI: QuestAPI {
    private(set) var queries: [String?] = []
    private var answers: [CheckedContinuation<Void, Never>] = []
    private let books = testServer()

    var waiting: Int { answers.count }

    func answerAll() async {
        for _ in 0 ..< 200 where answers.isEmpty {
            try? await Task.sleep(for: .milliseconds(10))
        }
        let held = answers
        answers = []
        held.forEach { $0.resume() }
    }

    func answerLast() {
        answers.popLast()?.resume()
    }

    func listBooks(query: String?) async throws -> BookList {
        queries.append(query)
        await withCheckedContinuation { answers.append($0) }
        return try await books.listBooks(query: query)
    }

    func getSummary() async throws -> Summary { throw unscripted }
    func loadExample() async throws -> Summary { throw unscripted }
    func previewBook(_: NewBook) async throws -> BookPreview { throw unscripted }
    func addBook(_: NewBook) async throws -> AddBookResult { throw unscripted }
    func deleteBook(id _: String) async throws { throw unscripted }
    func listAuthors() async throws -> [AuthorCard] { throw unscripted }
    func listAchievements() async throws -> [Achievement] { throw unscripted }

    private var unscripted: APIError { APIError(code: .server, message: "not scripted") }
}
