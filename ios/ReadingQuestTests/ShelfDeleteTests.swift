@testable import ReadingQuest
import XCTest

final class ShelfDeleteTests: XCTestCase {
    @MainActor
    private func model(fail: Set<APIOperation> = [], failWith: MockFailure = .unavailable, failTimes: Int? = nil)
        async -> ShelfModel
    {
        var config = MockConfig(scenario: .demo, latency: 0, fail: fail, failWith: failWith, persist: false)
        config.failTimes = failTimes
        let model = ShelfModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil))
        await model.load()
        return model
    }

    @MainActor
    private func row(_ model: ShelfModel, _ title: String) throws -> ShelfContent.Row {
        try XCTUnwrap(model.content?.rows.first { $0.title == title })
    }

    func testTheQuestionAsOnTheBoard() throws {
        let book = Book(
            id: "x", title: "Непобедимый", author: "Станислав Лем", pages: 224, genre: .fiction, rating: 4,
            finishedAt: "2026-10-27", xp: 78
        )
        let row = try XCTUnwrap(ShelfContent(list: BookList(items: [book], total: 1)).rows.first)
        XCTAssertEqual(row.deleteQuestion, "Убрать «Непобедимый»?")
        XCTAssertEqual(row.deleteMessage, "Опыт за книгу пропадёт: −78 XP.")
    }

    @MainActor
    func testDeletingTakesTheBookOffAndRecounts() async throws {
        let model = await model()
        let lem = try row(model, "Непобедимый")
        let deleted = await model.delete(lem)
        XCTAssertTrue(deleted)
        XCTAssertNil(model.content?.rows.first { $0.id == lem.id })
        XCTAssertEqual(model.content?.rows.count, 8)
        XCTAssertTrue(model.content?.summary.hasPrefix("8 книг · ") == true)
        XCTAssertNil(model.deleteError)
    }

    @MainActor
    func testAFailedDeleteKeepsTheBookAndSaysWhy() async throws {
        let model = await model(fail: [.deleteBook], failWith: .network)
        let lem = try row(model, "Непобедимый")
        let deleted = await model.delete(lem)
        XCTAssertFalse(deleted)
        XCTAssertEqual(model.content?.rows.count, 9, "the book is back")
        XCTAssertEqual(model.content?.rows.map(\.id).contains(lem.id), true)
        XCTAssertEqual(model.deleteError?.title, "«Непобедимый» осталась на полке")
        XCTAssertEqual(model.deleteError?.message, "Нет связи. Проверь интернет.")
    }

    @MainActor
    func testAServerFailureHasItsOwnText() async throws {
        let model = await model(fail: [.deleteBook], failWith: .server)
        _ = try await model.delete(row(model, "Солярис"))
        XCTAssertEqual(model.deleteError?.message, "Сервер не ответил.")
    }

    @MainActor
    func testRetryDeletesAndClearsTheError() async throws {
        let model = await model(fail: [.deleteBook], failWith: .network, failTimes: 1)
        _ = try await model.delete(row(model, "Непобедимый"))
        XCTAssertNotNil(model.deleteError)
        let deleted = await model.retryDelete()
        XCTAssertTrue(deleted)
        XCTAssertNil(model.deleteError)
        XCTAssertEqual(model.content?.rows.count, 8)
    }

    @MainActor
    func testABookAlreadyGoneIsNoError() async throws {
        let model = await model()
        let lem = try row(model, "Непобедимый")
        _ = await model.delete(lem)
        let again = await model.delete(lem) // e.g. deleted on another device
        XCTAssertTrue(again, "the shelf is as the reader wanted")
        XCTAssertNil(model.deleteError)
        XCTAssertEqual(model.content?.rows.count, 8)
    }

    @MainActor
    func testDeletingWhileSearchingUpdatesTheResults() async throws {
        let clock = ManualSleeper()
        let model = ShelfModel(api: testServer(), sleep: { await clock.sleep($0) })
        await model.load()
        model.query = "лем"
        await clock.release()
        await eventually { model.found != nil }
        let lem = try XCTUnwrap(model.found?.rows.first { $0.title == "Непобедимый" })
        _ = await model.delete(lem)
        XCTAssertEqual(model.found?.rows.map(\.title), ["Солярис"])
        XCTAssertEqual(model.found?.total, 8)
    }
}
