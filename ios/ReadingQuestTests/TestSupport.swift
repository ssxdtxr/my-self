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

/// A clock the test moves by hand: `sleep` waits until `release()`.
actor ManualSleeper {
    private var waiters: [CheckedContinuation<Void, Never>] = []

    var pending: Int { waiters.count }

    func sleep(_: Duration) async {
        await withCheckedContinuation { waiters.append($0) }
    }

    /// Waits (up to 2 s) until `count` tasks sleep: the model's task may not have got there yet.
    func waitForPending(_ count: Int = 1) async {
        for _ in 0 ..< 200 where waiters.count < count {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    /// Wakes every sleeping task, once at least one sleeps.
    func release() async {
        await waitForPending()
        let woken = waiters
        waiters = []
        woken.forEach { $0.resume() }
    }
}

/// Answers `previewBook` with xp = pages; each answer waits until the test lets it go, so answers can come late.
actor PreviewAPI: QuestAPI {
    private(set) var requests: [NewBook] = []
    private var answers: [CheckedContinuation<Void, Never>] = []
    var failing = false

    /// Waits (up to 2 s) until a request waits for its answer: the request may still be on its way.
    private func waitForRequest() async {
        for _ in 0 ..< 200 where answers.isEmpty {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    func answerAll() async {
        await waitForRequest()
        let waiting = answers
        answers = []
        waiting.forEach { $0.resume() }
    }

    func answerFirst() async {
        await waitForRequest()
        guard !answers.isEmpty else { return }
        answers.removeFirst().resume()
    }

    var waiting: Int { answers.count }

    func setFailing(_ value: Bool) { failing = value }

    func previewBook(_ book: NewBook) async throws -> BookPreview {
        requests.append(book)
        await withCheckedContinuation { answers.append($0) }
        if failing { throw APIError(code: .network, message: "Нет соединения с сервером") }
        return BookPreview(xp: book.pages, newAuthor: book.author != "Лем")
    }

    func getSummary() async throws -> Summary { throw unscripted }
    func loadExample() async throws -> Summary { throw unscripted }
    func listBooks(query _: String?) async throws -> BookList { throw unscripted }
    func addBook(_: NewBook) async throws -> AddBookResult { throw unscripted }
    func deleteBook(id _: String) async throws { throw unscripted }
    func listAuthors() async throws -> [AuthorCard] { throw unscripted }
    func listAchievements() async throws -> [Achievement] { throw unscripted }

    private var unscripted: APIError { APIError(code: .server, message: "not scripted") }
}

/// Lets queued tasks run (the model's preview task hops between actors).
/// The hop back to the main actor after an answer can take real time on a loaded simulator, so yields alternate
/// with short pauses.
func settle() async {
    for _ in 0 ..< 3 {
        for _ in 0 ..< 20 {
            await Task.yield()
        }
        try? await Task.sleep(for: .milliseconds(15))
    }
}

/// Waits (up to 2 s) until `condition` holds: for what happens on another actor after a release or an answer.
@MainActor
func eventually(_ condition: () async -> Bool) async {
    for _ in 0 ..< 200 {
        if await condition() { return }
        try? await Task.sleep(for: .milliseconds(10))
    }
}
