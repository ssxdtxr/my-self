@testable import ReadingQuest
import XCTest

/// The home's load error, retry and pull-to-refresh.
final class HomeErrorTests: XCTestCase {
    func testErrorTextsByCode() {
        let network = HomeErrorContent(error: networkError)
        XCTAssertEqual(network.title, "Не удалось загрузить прогресс")
        XCTAssertEqual(network.message, "Нет связи. Проверь интернет.")
        XCTAssertEqual(network.hint, "Книги и опыт никуда не делись — они хранятся на сервере.")
        for code in [APIError.Code.unavailable, .server] {
            XCTAssertEqual(
                HomeErrorContent(error: APIError(code: code, message: "")).message,
                "Сервер не ответил. Попробуй ещё раз."
            )
        }
        XCTAssertEqual(network.announcement, "Не удалось загрузить прогресс. Нет связи. Проверь интернет.")
    }

    @MainActor
    func testRetryAfterAFailureLoadsTheHome() async throws {
        let api = try ScriptedAPI(summaries: [.failure(networkError), .success(fixtureSummary("demo"))])
        let model = HomeModel(api: api, now: { testNow })
        await model.load()
        XCTAssertEqual(model.state, .failed(networkError))
        await model.retry()
        XCTAssertEqual(model.content?.level.title, "Архивариус")
        XCTAssertFalse(model.isRetrying)
    }

    @MainActor
    func testRetryingFlagWhileTheRequestIsInFlight() async throws {
        let config = MockConfig(scenario: .demo, latency: 400, fail: [], failWith: .unavailable, persist: false)
        let model = HomeModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil), now: { testNow })
        let task = Task { await model.retry() }
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertTrue(model.isRetrying)
        await task.value
        XCTAssertFalse(model.isRetrying)
    }

    @MainActor
    func testFailedRefreshKeepsTheDataAndShowsTheBanner() async throws {
        let demo = try fixtureSummary("demo")
        let api = ScriptedAPI(summaries: [.success(demo), .failure(networkError), .success(demo)])
        let model = HomeModel(api: api, now: { testNow })
        await model.load()
        let shown = model.content
        await model.refresh()
        XCTAssertEqual(model.content, shown, "the last data stays")
        XCTAssertEqual(model.refreshError, networkError)
        XCTAssertEqual(HomeContent.refreshFailed, "Не удалось обновить прогресс. Показаны последние данные.")
        await model.refresh()
        XCTAssertNil(model.refreshError, "a successful retry removes the banner")
    }

    @MainActor
    func testRefreshUpdatesTheData() async throws {
        let api = try ScriptedAPI(summaries: [.success(fixtureSummary("newbie")), .success(fixtureSummary("demo"))])
        let model = HomeModel(api: api, now: { testNow })
        await model.load()
        XCTAssertEqual(model.content?.stats.first?.value, "1")
        await model.refresh()
        XCTAssertEqual(model.content?.stats.first?.value, "9")
    }
}

/// `-failTimes` and `-failAfter`: break only some calls of the operations in `-fail`.
final class MockPartialFailureTests: XCTestCase {
    func testArguments() {
        let config = MockConfig(arguments: ["-fail", "getSummary", "-failTimes", "1", "-failAfter", "2"])
        XCTAssertEqual(config.failTimes, 1)
        XCTAssertEqual(config.failAfter, 2)
        XCTAssertNil(MockConfig(arguments: []).failTimes)
        XCTAssertEqual(MockConfig(arguments: []).failAfter, 0)
    }

    func testFailTimesBreaksOnlyTheFirstCalls() async throws {
        var config = MockConfig(scenario: .demo, latency: 0, fail: [.getSummary], failWith: .network, persist: false)
        config.failTimes = 1
        let server = MockQuestServer(config: config, now: { testNow }, storage: nil)
        do {
            _ = try await server.getSummary()
            XCTFail("первый вызов должен сломаться")
        } catch {}
        let summary = try await server.getSummary()
        XCTAssertEqual(summary.bookCount, 9)
    }

    func testFailAfterLetsTheFirstCallsThrough() async throws {
        var config = MockConfig(scenario: .demo, latency: 0, fail: [.getSummary], failWith: .network, persist: false)
        config.failAfter = 1
        let server = MockQuestServer(config: config, now: { testNow }, storage: nil)
        _ = try await server.getSummary()
        do {
            _ = try await server.getSummary()
            XCTFail("второй вызов должен сломаться")
        } catch {
            XCTAssertEqual((error as? APIError)?.code, .network)
        }
    }
}

final class HomeExampleErrorTests: XCTestCase {
    @MainActor
    func testRetryAfterAFailedExampleLoadsIt() async throws {
        let demo = try fixtureSummary("demo")
        let empty = try fixtureSummary("empty")
        let api = ScriptedAPI(summaries: [.success(empty)], examples: [.failure(networkError), .success(demo)])
        let model = HomeModel(api: api, now: { testNow })
        await model.load()
        await model.loadExample()
        XCTAssertEqual(model.exampleError, networkError)
        XCTAssertEqual(ExampleErrorContent.title, "Не удалось загрузить пример")
        await model.loadExample()
        XCTAssertNil(model.exampleError)
        XCTAssertEqual(model.content?.stats.first?.value, "9")
    }
}
