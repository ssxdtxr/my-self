@testable import ReadingQuest
import XCTest

final class AddBookModelTests: XCTestCase {
    @MainActor
    private func filled(_ server: MockQuestServer = testServer()) -> AddBookModel {
        let model = AddBookModel(api: server, now: { testNow })
        model.title = "Дюна"
        model.author = "Фрэнк Герберт"
        model.pages = "688"
        return model
    }

    @MainActor
    func testDefaults() {
        let model = AddBookModel(api: testServer(), now: { testNow })
        XCTAssertEqual(model.genre, .fiction)
        XCTAssertEqual(model.rating, 4)
        XCTAssertEqual(LocalDate.string(from: model.finishedAt), "2026-12-16")
        XCTAssertEqual(LocalDate.string(from: model.latestDate), "2026-12-16", "no date after today")
        XCTAssertFalse(model.canSave)
        XCTAssertNil(model.draft)
        XCTAssertEqual(model.state, .editing)
    }

    @MainActor
    func testTheButtonWaitsForTitleAuthorAndPages() {
        let model = AddBookModel(api: testServer(), now: { testNow })
        model.title = "Дюна"
        model.author = "  "
        model.pages = "688"
        XCTAssertFalse(model.canSave, "a blank author")
        model.author = "Фрэнк Герберт"
        model.pages = ""
        XCTAssertFalse(model.canSave, "no pages")
        model.pages = "6x8"
        XCTAssertFalse(model.canSave, "not a number")
        model.pages = "688"
        XCTAssertTrue(model.canSave)
    }

    @MainActor
    func testTheDraftIsTheNewBookAsTyped() {
        let model = filled()
        model.title = " Дюна "
        model.genre = .classics
        model.rating = 5
        model.finishedAt = localDate(2026, 12, 15)
        XCTAssertEqual(model.draft, NewBook(
            title: " Дюна ", author: "Фрэнк Герберт", pages: 688, genre: .classics, rating: 5, finishedAt: "2026-12-15"
        ), "the server trims")
    }

    @MainActor
    func testSavingGoesThroughSavingToSaved() async throws {
        let config = MockConfig(scenario: .demo, latency: 200, fail: [], failWith: .unavailable, persist: false)
        let model = filled(MockQuestServer(config: config, now: { testNow }, storage: nil))
        let task = Task { await model.save() }
        for _ in 0 ..< 100 where model.state == .editing {
            await Task.yield()
        }
        XCTAssertEqual(model.state, .saving)
        XCTAssertFalse(model.canSave, "no second tap while saving")
        await task.value
        guard case let .saved(result) = model.state else { return XCTFail("not saved: \(model.state)") }
        XCTAssertEqual(result.book.title, "Дюна")
    }

    @MainActor
    func testASecondTapDoesNotSaveTheBookTwice() async throws {
        let config = MockConfig(scenario: .demo, latency: 200, fail: [], failWith: .unavailable, persist: false)
        let server = MockQuestServer(config: config, now: { testNow }, storage: nil)
        let model = filled(server)
        async let first: Void = model.save()
        async let second: Void = model.save()
        _ = await (first, second)
        let list = try await server.listBooks(query: nil)
        XCTAssertEqual(list.total, 10)
    }

    @MainActor
    func testAFailedSaveKeepsWhatWasTyped() async {
        let model = filled(testServer(fail: [.addBook], failWith: .network))
        await model.save()
        XCTAssertEqual(model.state, .failed(APIError(code: .network, message: "Нет соединения с сервером")))
        XCTAssertEqual(model.title, "Дюна")
        XCTAssertTrue(model.canSave, "can try again")
    }

    @MainActor
    func testRatingIsReadAsOutOfFive() {
        let model = AddBookModel(api: testServer(), now: { testNow })
        XCTAssertEqual(model.ratingValue, "4 из 5")
        model.adjustRating(by: 1)
        model.adjustRating(by: 1)
        XCTAssertEqual(model.rating, 5, "stops at 5")
        model.adjustRating(by: -9)
        XCTAssertEqual(model.rating, 1, "stops at 1")
    }
}

final class AddBookDirtyTests: XCTestCase {
    @MainActor
    func testTheFormIsChangedOnceAnyFieldDiffersFromTheDefaults() {
        let changes: [(String, (AddBookModel) -> Void)] = [
            ("title", { $0.title = "Д" }),
            ("author", { $0.author = "Ф" }),
            ("pages", { $0.pages = "1" }),
            ("genre", { $0.genre = .poetry }),
            ("rating", { $0.rating = 5 }),
            ("date", { $0.finishedAt = localDate(2026, 12, 1) }),
        ]
        for (name, change) in changes {
            let model = AddBookModel(api: testServer(), now: { testNow }, sleep: { _ in })
            XCTAssertFalse(model.isChanged, "defaults: \(name)")
            change(model)
            XCTAssertTrue(model.isChanged, name)
        }
    }

    @MainActor
    func testTypingSpacesOnlyIsNoChange() {
        let model = AddBookModel(api: testServer(), now: { testNow }, sleep: { _ in })
        model.title = "   "
        XCTAssertFalse(model.isChanged)
    }

    @MainActor
    func testTheSameDayLaterIsNoChange() {
        let model = AddBookModel(api: testServer(), now: { testNow }, sleep: { _ in })
        model.finishedAt = testNow.addingTimeInterval(3600)
        XCTAssertFalse(model.isChanged, "the picker may move the time, not the day")
    }
}
