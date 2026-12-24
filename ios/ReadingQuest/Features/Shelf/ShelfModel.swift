import Foundation
import Observation

/// State of the shelf: loads the reader's books and turns them into `ShelfContent`.
@MainActor
@Observable
final class ShelfModel {
    enum State: Equatable {
        case loading
        case loaded(ShelfContent)
        case failed(APIError)
    }

    private(set) var state: State = .loading
    /// The search field. A pause after typing asks the server (ticket 029).
    var query = "" {
        didSet { if query != oldValue { queryChanged() } }
    }

    /// Search results for `query`; nil while it is blank or before the first answer.
    private(set) var found: ShelfContent?
    static let searchDelay: Duration = .milliseconds(300)

    var content: ShelfContent? {
        if case let .loaded(content) = state { return content }
        return nil
    }

    private let api: any QuestAPI
    private let sleep: @Sendable (Duration) async -> Void
    private var searchTask: Task<Void, Never>?

    init(
        api: any QuestAPI,
        sleep: @escaping @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        self.api = api
        self.sleep = sleep
    }

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    func load() async {
        do {
            state = try await .loaded(ShelfContent(list: api.listBooks(query: nil)))
        } catch is CancellationError {
            // The screen went away; keep what is shown.
        } catch {
            state = .failed(Self.apiError(error))
        }
    }

    /// After a book was added or removed: the shelf stays on screen during the request and on failure.
    func refresh() async {
        guard case .loaded = state else { return await load() }
        if let list = try? await api.listBooks(query: nil) {
            state = .loaded(ShelfContent(list: list))
        }
        if !trimmedQuery.isEmpty { await search(trimmedQuery) }
    }

    private func queryChanged() {
        searchTask?.cancel()
        let text = trimmedQuery
        guard !text.isEmpty else {
            found = nil
            return
        }
        searchTask = Task { [sleep] in
            await sleep(Self.searchDelay)
            guard !Task.isCancelled else { return }
            await search(text)
        }
    }

    /// Shows the answer only if the field still says `text`: a late answer for older text is dropped. A failed
    /// search keeps what is shown.
    private func search(_ text: String) async {
        guard let list = try? await api.listBooks(query: text), !Task.isCancelled, text == trimmedQuery else { return }
        found = ShelfContent(list: list)
    }

    private static func apiError(_ error: Error) -> APIError {
        error as? APIError ?? APIError(code: .server, message: "Ошибка на сервере")
    }
}
