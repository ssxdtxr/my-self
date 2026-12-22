@testable import ReadingQuest
import XCTest

final class AppDependenciesTests: XCTestCase {
    func testLaunchArgumentsConfigureTheMockServer() async throws {
        let dependencies = AppDependencies.launch(arguments: [
            "ReadingQuest", "-scenario", "newbie", "-latency", "0", "-persist", "0", "-now", "2026-12-16",
        ])
        XCTAssertEqual(dependencies.now(), testNow)
        let summary = try await dependencies.api.getSummary()
        XCTAssertEqual(summary.bookCount, 1)
        XCTAssertEqual(summary.questsResetAt, "2026-12-21")
    }

    func testLaunchFailureArgumentsReachTheServer() async {
        let dependencies = AppDependencies.launch(arguments: [
            "-latency", "0", "-persist", "0", "-fail", "getSummary", "-failWith", "network",
        ])
        do {
            _ = try await dependencies.api.getSummary()
            XCTFail("ожидалась ошибка")
        } catch {
            XCTAssertEqual((error as? APIError)?.code, .network)
        }
    }
}
