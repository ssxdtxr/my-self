@testable import ReadingQuest
import XCTest

/// Wednesday 16 December 2026: the day the reference summaries were taken on.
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
    return MockQuestServer(config: config, now: { now }, storage: nil, newID: { "new" })
}

/// A reference summary from `Fixtures/` (see docs/ios.md, «Reference summaries»).
func fixtureSummary(_ name: String) throws -> Summary {
    let bundle = Bundle(for: FixtureToken.self)
    let url = try XCTUnwrap(
        bundle.url(forResource: "summary-\(name)", withExtension: "json", subdirectory: "Fixtures"),
        "нет фикстуры \(name)"
    )
    return try JSONDecoder().decode(Summary.self, from: Data(contentsOf: url))
}

private final class FixtureToken {}

/// A fake API that answers `getSummary` from a script, one result per call (the last one repeats).
actor ScriptedAPI: QuestAPI {
    private var summaries: [Result<Summary, APIError>]
    private var examples: [Result<Summary, APIError>]
    private(set) var summaryCalls = 0

    init(summaries: [Result<Summary, APIError>], examples: [Result<Summary, APIError>] = []) {
        self.summaries = summaries
        self.examples = examples
    }

    func getSummary() async throws -> Summary {
        summaryCalls += 1
        return try next(&summaries).get()
    }

    func loadExample() async throws -> Summary {
        try next(&examples).get()
    }

    // The home screen calls only the two above.
    func listBooks(query _: String?) async throws -> BookList { throw unscripted }
    func previewBook(_: NewBook) async throws -> BookPreview { throw unscripted }
    func addBook(_: NewBook) async throws -> AddBookResult { throw unscripted }
    func deleteBook(id _: String) async throws { throw unscripted }
    func listAuthors() async throws -> [AuthorCard] { throw unscripted }
    func listAchievements() async throws -> [Achievement] { throw unscripted }

    private var unscripted: APIError { APIError(code: .server, message: "not scripted") }

    private func next(_ script: inout [Result<Summary, APIError>]) -> Result<Summary, APIError> {
        guard let first = script.first else { return .failure(APIError(code: .server, message: "нет ответа")) }
        if script.count > 1 { script.removeFirst() }
        return first
    }
}

let networkError = APIError(code: .network, message: "Нет соединения с сервером")
