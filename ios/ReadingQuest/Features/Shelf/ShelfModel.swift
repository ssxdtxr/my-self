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

    var content: ShelfContent? {
        if case let .loaded(content) = state { return content }
        return nil
    }

    private let api: any QuestAPI

    init(api: any QuestAPI) {
        self.api = api
    }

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
    }

    private static func apiError(_ error: Error) -> APIError {
        error as? APIError ?? APIError(code: .server, message: "Ошибка на сервере")
    }
}
