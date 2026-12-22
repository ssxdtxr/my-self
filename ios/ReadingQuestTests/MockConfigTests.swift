@testable import ReadingQuest
import XCTest

final class MockConfigTests: XCTestCase {
    func testDefaultsWithoutArguments() {
        let config = MockConfig(arguments: ["ReadingQuest"])
        XCTAssertEqual(config.scenario, .demo)
        XCTAssertEqual(config.latency, 450)
        XCTAssertEqual(config.fail, [])
        XCTAssertEqual(config.failWith, .unavailable)
        XCTAssertTrue(config.persist)
        XCTAssertNil(config.now)
    }

    func testReadsEveryArgument() {
        let config = MockConfig(arguments: [
            "ReadingQuest", "-scenario", "quests-done", "-latency", "1500", "-fail", "getSummary, addBook",
            "-failWith", "network", "-persist", "0", "-now", "2026-12-16",
        ])
        XCTAssertEqual(config.scenario, .questsDone)
        XCTAssertEqual(config.latency, 1500)
        XCTAssertEqual(config.fail, [.getSummary, .addBook])
        XCTAssertEqual(config.failWith, .network)
        XCTAssertFalse(config.persist)
        XCTAssertEqual(config.now, testNow)
    }

    func testFailAllBreaksEveryOperation() {
        let config = MockConfig(arguments: ["-fail", "all"])
        XCTAssertEqual(config.fail, Set(APIOperation.allCases))
    }

    func testUnknownValuesFallBackToDefaults() {
        let config = MockConfig(arguments: [
            "-scenario", "nope", "-latency", "-5", "-fail", "nothing", "-failWith", "boom", "-persist", "yes",
            "-now", "16.12.2026",
        ])
        XCTAssertEqual(config.scenario, .demo)
        XCTAssertEqual(config.latency, 450)
        XCTAssertEqual(config.fail, [])
        XCTAssertEqual(config.failWith, .unavailable)
        XCTAssertTrue(config.persist)
        XCTAssertNil(config.now)
    }

    func testIgnoresSystemArgumentsAndAFlagWithoutValue() {
        let config = MockConfig(arguments: ["-NSDoubleLocalizedStrings", "YES", "-scenario"])
        XCTAssertEqual(config.scenario, .demo)
    }
}
