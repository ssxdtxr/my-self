@testable import ReadingQuest
import XCTest

final class ShelfContentTests: XCTestCase {
    private let bulgakov = Book(
        id: "1", title: "Мастер и Маргарита", author: "Михаил Булгаков", pages: 480, genre: .classics, rating: 5,
        finishedAt: "2026-12-15", xp: 120
    )
    private let lem = Book(
        id: "2", title: "Непобедимый", author: "Станислав Лем", pages: 224, genre: .fiction, rating: 4,
        finishedAt: "2026-10-27", xp: 78
    )

    func testTheSummaryCountsBooksPagesAndGenres() {
        let content = ShelfContent(list: BookList(items: [bulgakov, lem], total: 2))
        XCTAssertEqual(content.summary, "2 книги · 704 страницы · жанров: 2")
        let one = ShelfContent(list: BookList(items: [bulgakov], total: 1))
        XCTAssertEqual(one.summary, "1 книга · 480 страниц · жанров: 1")
    }

    func testLargeNumbersAreGrouped() {
        let big = Book(
            id: "3", title: "Война и мир", author: "Лев Толстой", pages: 3104, genre: .classics, rating: 5,
            finishedAt: "2026-12-01", xp: 300
        )
        XCTAssertEqual(
            ShelfContent(list: BookList(items: [big], total: 1)).summary,
            "1 книга · 3\u{00A0}104 страницы · жанров: 1",
            "a non-breaking space inside the number"
        )
    }

    func testARowAsOnTheBoard() throws {
        let row = try XCTUnwrap(ShelfContent(list: BookList(items: [bulgakov], total: 1)).rows.first)
        XCTAssertEqual(row.id, "1")
        XCTAssertEqual(row.title, "Мастер и Маргарита")
        XCTAssertEqual(row.author, "Михаил Булгаков")
        XCTAssertEqual(row.initial, "М")
        XCTAssertEqual(row.genre, .classics)
        XCTAssertEqual(row.stars, "★★★★★")
        XCTAssertEqual(row.details, ["480 стр.", "Классика", "15 дек."])
        XCTAssertEqual(row.xp, "+120")
        XCTAssertEqual(row.deleteLabel, "Удалить «Мастер и Маргарита»")
        XCTAssertEqual(
            row.accessibilityLabel,
            "Мастер и Маргарита, Михаил Булгаков. Оценка 5 из 5. 480 страниц, классика, 15 декабря. Плюс 120 опыта"
        )
    }

    func testFourStarsAndAnOctoberDate() throws {
        let row = try XCTUnwrap(ShelfContent(list: BookList(items: [lem], total: 1)).rows.first)
        XCTAssertEqual(row.stars, "★★★★☆")
        XCTAssertEqual(row.details.last, "27 окт.")
        XCTAssertTrue(row.accessibilityLabel.contains("Оценка 4 из 5. 224 страницы, фантастика, 27 октября"))
    }

    func testAnEmptyShelfHasNoRows() {
        let content = ShelfContent(list: BookList(items: [], total: 0))
        XCTAssertTrue(content.rows.isEmpty)
        XCTAssertTrue(content.isEmpty)
    }
}

final class ShelfModelTests: XCTestCase {
    @MainActor
    func testLoadsTheDemoShelfNewestFirst() async throws {
        let model = ShelfModel(api: testServer())
        XCTAssertEqual(model.state, .loading)
        await model.load()
        let content = try XCTUnwrap(model.content)
        XCTAssertEqual(content.rows.count, 9)
        XCTAssertEqual(content.rows.first?.title, "Мастер и Маргарита")
        XCTAssertTrue(content.summary.hasPrefix("9 книг · "))
        XCTAssertTrue(content.summary.hasSuffix(" · жанров: 3"))
    }

    @MainActor
    func testAFailureIsKept() async {
        let model = ShelfModel(api: testServer(fail: [.listBooks], failWith: .network))
        await model.load()
        XCTAssertEqual(model.state, .failed(APIError(code: .network, message: "Нет соединения с сервером")))
    }

    @MainActor
    func testARefreshKeepsTheShelfOnFailure() async {
        var config = MockConfig(scenario: .demo, latency: 0, fail: [.listBooks], failWith: .network, persist: false)
        config.failAfter = 1
        let model = ShelfModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil))
        await model.load()
        let before = model.content
        XCTAssertNotNil(before)
        await model.refresh()
        XCTAssertEqual(model.content, before)
    }
}
