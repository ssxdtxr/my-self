@testable import ReadingQuest
import XCTest

final class MockServerTests: XCTestCase {
    func testFailingCallThrowsTheConfiguredError() async {
        for (failure, message) in [
            (MockFailure.network, "Нет соединения с сервером"),
            (.unavailable, "Сервер временно недоступен"),
            (.server, "Ошибка на сервере"),
        ] {
            do {
                _ = try await testServer(fail: [.getSummary], failWith: failure).getSummary()
                XCTFail("ожидалась ошибка \(failure)")
            } catch let error as APIError {
                XCTAssertEqual(error.code.rawValue, failure.rawValue)
                XCTAssertEqual(error.message, message)
            } catch {
                XCTFail("неожиданная ошибка \(error)")
            }
        }
    }

    func testOtherOperationsFailingDoNotBreakTheSummary() async throws {
        let summary = try await testServer(fail: [.addBook]).getSummary()
        XCTAssertEqual(summary.bookCount, 9)
    }

    func testLatencyDelaysTheAnswer() async throws {
        let config = MockConfig(scenario: .empty, latency: 300, fail: [], failWith: .unavailable, persist: false)
        let server = MockQuestServer(config: config, now: { testNow }, storage: nil)
        let start = ContinuousClock.now
        _ = try await server.getSummary()
        XCTAssertGreaterThanOrEqual(ContinuousClock.now - start, .milliseconds(300))
    }

    func testPersistedShelfIsSavedPerScenarioAndReadBack() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let storage = FileMockStorage(directory: dir)
        let config = MockConfig(scenario: .newbie, latency: 0, fail: [], failWith: .unavailable, persist: true)

        let first = try await MockQuestServer(config: config, now: { testNow }, storage: storage).getSummary()
        let file = dir.appendingPathComponent("newbie.json")
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
        let saved = try JSONDecoder().decode([Book].self, from: Data(contentsOf: file))
        XCTAssertEqual(saved.map(\.title), ["Маленький принц"])

        let again = try await MockQuestServer(config: config, now: { testNow }, storage: storage).getSummary()
        XCTAssertEqual(again, first)
    }

    func testBrokenSavedShelfFallsBackToTheSeed() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: dir.appendingPathComponent("demo.json"))
        let config = MockConfig(scenario: .demo, latency: 0, fail: [], failWith: .unavailable, persist: true)
        let summary = try await MockQuestServer(
            config: config,
            now: { testNow },
            storage: FileMockStorage(directory: dir)
        )
        .getSummary()
        XCTAssertEqual(summary.bookCount, 9)
    }

    func testWithoutPersistNothingIsWritten() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let config = MockConfig(scenario: .demo, latency: 0, fail: [], failWith: .unavailable, persist: false)
        _ = try await MockQuestServer(config: config, now: { testNow }, storage: FileMockStorage(directory: dir))
            .getSummary()
        XCTAssertFalse(FileManager.default.fileExists(atPath: dir.path))
    }
}
