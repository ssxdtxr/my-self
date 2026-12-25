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
        /// «Пример»: the example shelf is on its way.
        case loadingExample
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

    /// «Повторить» on the load error is in flight.
    private(set) var isRetrying = false
    /// The example did not load; the screen shows an alert, as on the home.
    private(set) var exampleError: APIError?

    func retry() async {
        isRetrying = true
        defer { isRetrying = false }
        await load()
    }

    /// Replaces the (empty) shelf with the example. On failure the shelf stays as it was and `exampleError` is set.
    func loadExample() async {
        let before = state
        exampleError = nil
        state = .loadingExample
        do {
            _ = try await api.loadExample()
            state = try await .loaded(ShelfContent(list: api.listBooks(query: nil)))
        } catch is CancellationError {
            state = before
        } catch {
            exampleError = Self.apiError(error)
            state = before
        }
    }

    func dismissExampleError() {
        exampleError = nil
    }

    /// The last delete failed: the book is back with a banner (ticket 030).
    private(set) var deleteError: ShelfDeleteError?

    /// Takes the book off at once and asks the server. On failure the book comes back and `deleteError` says why;
    /// a book already gone counts as done. Returns whether the book is off the shelf.
    func delete(_ row: ShelfContent.Row) async -> Bool {
        deleteError = nil
        let before = (state, found)
        if case let .loaded(content) = state { state = .loaded(content.removing(row.id)) }
        found = found?.removing(row.id)
        do {
            try await api.deleteBook(id: row.id)
        } catch let error as APIError where error.code == .notFound {
            // Gone already (another device, a double tap): the shelf is as the reader wanted.
        } catch {
            (state, found) = before
            deleteError = ShelfDeleteError(row: row, error: Self.apiError(error))
            return false
        }
        await refresh()
        return true
    }

    /// «Повторить» on the banner.
    func retryDelete() async -> Bool {
        guard let row = deleteError?.row else { return false }
        return await delete(row)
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
