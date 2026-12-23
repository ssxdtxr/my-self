@testable import ReadingQuest
import XCTest

/// `loadExample`: the reader's books are replaced by the example shelf (the `demo` scenario).
final class MockExampleTests: XCTestCase {
    /// The demo reference summary with the example's book ids.
    private func exampleSummary() throws -> Summary {
        var summary = try fixtureSummary("demo")
        summary.recentBooks = summary.recentBooks.map { book in
            var book = book
            book.id = book.id.replacingOccurrences(of: "demo-", with: "example-")
            return book
        }
        return summary
    }

    func testReplacesAnEmptyShelfWithTheExample() async throws {
        let server = testServer(scenario: .empty)
        let loaded = try await server.loadExample()
        XCTAssertEqual(loaded, try exampleSummary())
        let summary = try await server.getSummary()
        XCTAssertEqual(summary, loaded)
    }

    func testReplacesTheReadersOwnBooks() async throws {
        let server = testServer(scenario: .newbie)
        let summary = try await server.loadExample()
        XCTAssertEqual(summary.bookCount, 9)
        XCTAssertFalse(summary.recentBooks.contains { $0.title == "Маленький принц" })
        XCTAssertTrue(summary.recentBooks.allSatisfy { $0.id.hasPrefix("example-") })
    }

    func testTheExampleIsSavedLikeAnyShelf() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let storage = FileMockStorage(directory: dir)
        let config = MockConfig(scenario: .empty, latency: 0, fail: [], failWith: .unavailable, persist: true)
        _ = try await MockQuestServer(config: config, now: { testNow }, storage: storage).loadExample()
        let again = try await MockQuestServer(config: config, now: { testNow }, storage: storage).getSummary()
        XCTAssertEqual(again.bookCount, 9)
    }

    func testFailureLeavesTheBooksAlone() async throws {
        let server = testServer(scenario: .newbie, fail: [.loadExample], failWith: .network)
        do {
            _ = try await server.loadExample()
            XCTFail("ожидалась ошибка")
        } catch {
            XCTAssertEqual(error as? APIError, APIError(code: .network, message: "Нет соединения с сервером"))
        }
        let summary = try await server.getSummary()
        XCTAssertEqual(summary.bookCount, 1)
    }

    func testLatencyDelaysTheExample() async throws {
        let config = MockConfig(scenario: .empty, latency: 300, fail: [], failWith: .unavailable, persist: false)
        let server = MockQuestServer(config: config, now: { testNow }, storage: nil)
        let start = ContinuousClock.now
        _ = try await server.loadExample()
        XCTAssertGreaterThanOrEqual(ContinuousClock.now - start, .milliseconds(300))
    }

    func testLaunchArgumentNamesTheOperation() {
        XCTAssertEqual(MockConfig(arguments: ["-fail", "loadExample"]).fail, [.loadExample])
    }
}
