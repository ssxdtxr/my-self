import Foundation
import Observation

/// State of the home screen: loads the summary and turns it into `HomeContent`.
@MainActor
@Observable
final class HomeModel {
    enum State: Equatable {
        case loading
        case loaded(HomeContent)
        case failed(APIError)
        /// «Посмотреть на примере» / «Пример»: the example shelf is on its way.
        case loadingExample
    }

    private(set) var state: State = .loading
    /// The example did not load; the screen shows an alert (ticket 021).
    private(set) var exampleError: APIError?

    var content: HomeContent? {
        if case let .loaded(content) = state { return content }
        return nil
    }

    private let api: any QuestAPI
    private let now: @Sendable () -> Date

    init(api: any QuestAPI, now: @escaping @Sendable () -> Date) {
        self.api = api
        self.now = now
    }

    func load() async {
        do {
            let summary = try await api.getSummary()
            state = .loaded(HomeContent(summary: summary, today: now()))
        } catch is CancellationError {
            // The screen went away; keep what is shown.
        } catch {
            state = .failed(Self.apiError(error))
        }
    }

    /// Replaces the reader's books with the example shelf. On failure the home goes back to what it showed
    /// (or loads, if nothing was shown yet) and `exampleError` is set.
    func loadExample() async {
        let before = state
        exampleError = nil
        state = .loadingExample
        do {
            let summary = try await api.loadExample()
            state = .loaded(HomeContent(summary: summary, today: now()))
        } catch is CancellationError {
            state = before
        } catch {
            exampleError = Self.apiError(error)
            if case .loaded = before {
                state = before
            } else {
                state = .loading
                await load()
            }
        }
    }

    func dismissExampleError() {
        exampleError = nil
    }

    private static func apiError(_ error: Error) -> APIError {
        error as? APIError ?? APIError(code: .server, message: "Ошибка на сервере")
    }
}
