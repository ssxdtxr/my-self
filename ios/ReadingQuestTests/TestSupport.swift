@testable import ReadingQuest
import XCTest

/// Wednesday 16 December 2026, like `TEST_NOW` on the web.
let testNow = localDate(2026, 12, 16)

func localDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day)) ?? .distantPast
}

/// A mock server with no delay and no disk, fixed on `now`.
func testServer(
    scenario: Scenario = .demo,
    fail: Set<APIOperation> = [],
    failWith: MockFailure = .unavailable,
    now: Date = testNow
) -> MockQuestServer {
    let config = MockConfig(scenario: scenario, latency: 0, fail: fail, failWith: failWith, persist: false)
    return MockQuestServer(config: config, now: { now }, storage: nil)
}

/// A summary exported from the web mock by `scripts/export-mock-fixtures.mjs`.
func fixtureSummary(_ name: String) throws -> Summary {
    let bundle = Bundle(for: FixtureToken.self)
    let url = try XCTUnwrap(
        bundle.url(forResource: "summary-\(name)", withExtension: "json", subdirectory: "Fixtures"),
        "нет фикстуры \(name)"
    )
    return try JSONDecoder().decode(Summary.self, from: Data(contentsOf: url))
}

private final class FixtureToken {}
