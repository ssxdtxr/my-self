@testable import ReadingQuest
import XCTest

final class HomeModelTests: XCTestCase {
    @MainActor
    func testLoadsTheSummary() async {
        let model = HomeModel(api: testServer(), now: { testNow })
        XCTAssertEqual(model.state, .loading)
        await model.load()
        guard case let .loaded(content) = model.state else {
            return XCTFail("ожидалась загруженная главная, а не \(model.state)")
        }
        XCTAssertEqual(content.level.title, "Архивариус")
        XCTAssertEqual(content.today, "Среда, 16 декабря")
    }

    @MainActor
    func testFailureIsKept() async {
        let model = HomeModel(api: testServer(fail: [.getSummary], failWith: .network), now: { testNow })
        await model.load()
        XCTAssertEqual(model.state, .failed(APIError(code: .network, message: "Нет соединения с сервером")))
    }
}

final class HomeModelExampleTests: XCTestCase {
    @MainActor
    func testLoadsTheExampleInPlaceOfAnEmptyShelf() async {
        let model = HomeModel(api: testServer(scenario: .empty), now: { testNow })
        await model.load()
        XCTAssertNotNil(model.content?.start)
        await model.loadExample()
        XCTAssertEqual(model.content?.stats.first?.accessibilityLabel, "9 книг")
        XCTAssertEqual(model.content?.level.caption, "Уровень 5")
        XCTAssertNil(model.exampleError)
    }

    @MainActor
    func testShowsTheExampleLoadingWhileItComes() async {
        let config = MockConfig(scenario: .empty, latency: 400, fail: [], failWith: .unavailable, persist: false)
        let model = HomeModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil), now: { testNow })
        let task = Task { await model.loadExample() }
        try? await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(model.state, .loadingExample)
        await task.value
        XCTAssertEqual(model.content?.stats.first?.value, "9")
    }

    @MainActor
    func testExampleFailureKeepsTheHomeAndRemembersTheError() async {
        let model = HomeModel(
            api: testServer(scenario: .empty, fail: [.loadExample], failWith: .network),
            now: { testNow }
        )
        await model.load()
        await model.loadExample()
        XCTAssertNotNil(model.content?.start, "the empty home stays")
        XCTAssertEqual(model.exampleError, APIError(code: .network, message: "Нет соединения с сервером"))
    }

    @MainActor
    func testExampleFailureBeforeTheHomeLoadedStillShowsTheHome() async {
        let model = HomeModel(api: testServer(scenario: .empty, fail: [.loadExample]), now: { testNow })
        await model.loadExample()
        XCTAssertNotNil(model.content?.start)
        XCTAssertNotNil(model.exampleError)
        model.dismissExampleError()
        XCTAssertNil(model.exampleError)
    }
}
