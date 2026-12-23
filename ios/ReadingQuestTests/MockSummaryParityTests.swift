@testable import ReadingQuest
import XCTest

/// The mock server returns exactly the reference summaries (taken from the original rules implementation) for the
/// same shelf and day. A change to the rules must update the fixtures on purpose.
final class MockSummaryParityTests: XCTestCase {
    func testEveryScenarioMatchesTheWebMockOn16December() async throws {
        for scenario in Scenario.allCases {
            let summary = try await testServer(scenario: scenario).getSummary()
            let expected = try fixtureSummary(scenario.rawValue)
            XCTAssertEqual(summary, expected, "сценарий \(scenario.rawValue)")
        }
    }

    func testDemoOnSundayAndMondayMatchesTheWebMock() async throws {
        for day in [20, 21] {
            let summary = try await testServer(now: localDate(2026, 12, day)).getSummary()
            XCTAssertEqual(summary, try fixtureSummary("demo-2026-12-\(day)"), "\(day) декабря")
        }
    }

    func testDemoNumbersFromTheBoard() async throws {
        let summary = try await testServer().getSummary()
        XCTAssertEqual(summary.xp, 1758)
        XCTAssertEqual(summary.level, 5)
        XCTAssertEqual(summary.levelTitle, "Архивариус")
        XCTAssertEqual(summary.xpIntoLevel, 158)
        XCTAssertEqual(summary.xpPerLevel, 400)
        XCTAssertEqual(summary.weekStreak, 9)
        XCTAssertEqual(summary.recentWeeks.count, 8)
        XCTAssertEqual(
            summary.recentBooks.map(\.title),
            ["Мастер и Маргарита", "Сто лет одиночества", "Преступление и наказание"]
        )
        XCTAssertTrue(summary.recentBooks.allSatisfy { $0.xp > 0 })
    }

    func testQuestsStartOverNextMonday() async throws {
        let summary = try await testServer().getSummary()
        XCTAssertEqual(summary.questsResetAt, "2026-12-21")
    }

    func testEmptyShelf() async throws {
        let summary = try await testServer(scenario: .empty).getSummary()
        XCTAssertEqual(summary.bookCount, 0)
        XCTAssertEqual(summary.level, 1)
        XCTAssertTrue(summary.recentBooks.isEmpty)
    }

    func testQuestsDoneWhateverTheWeekday() async throws {
        for day in [14, 16, 20] {
            let summary = try await testServer(scenario: .questsDone, now: localDate(2026, 12, day)).getSummary()
            XCTAssertTrue(summary.quests.allSatisfy(\.done), "\(day) декабря")
            XCTAssertGreaterThan(summary.weekStreak, 0)
        }
    }
}
