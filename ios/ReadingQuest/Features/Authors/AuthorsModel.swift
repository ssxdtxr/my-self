import Foundation
import Observation

/// State of the author collection: loads the cards and turns them into `AuthorsContent`.
@MainActor
@Observable
final class AuthorsModel {
    enum State: Equatable {
        case loading
        case loaded(AuthorsContent)
        case failed(APIError)
    }

    private(set) var state: State = .loading
    /// «Повторить» on the load error is in flight.
    private(set) var isRetrying = false

    var content: AuthorsContent? {
        if case let .loaded(content) = state { return content }
        return nil
    }

    private let api: any QuestAPI

    init(api: any QuestAPI) {
        self.api = api
    }

    func load() async {
        do {
            state = try await .loaded(AuthorsContent(cards: api.listAuthors()))
        } catch is CancellationError {
            // The screen went away; keep what is shown.
        } catch {
            state = .failed(error as? APIError ?? APIError(code: .server, message: "Ошибка на сервере"))
        }
    }

    /// After a book was added or removed: the cards stay on screen during the request and on failure.
    func refresh() async {
        guard case .loaded = state else { return await load() }
        if let cards = try? await api.listAuthors() {
            state = .loaded(AuthorsContent(cards: cards))
        }
    }

    func retry() async {
        isRetrying = true
        defer { isRetrying = false }
        await load()
    }
}
