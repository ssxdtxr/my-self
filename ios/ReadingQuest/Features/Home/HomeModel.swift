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
    }

    private(set) var state: State = .loading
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
        } catch let error as APIError {
            state = .failed(error)
        } catch is CancellationError {
            // The screen went away; keep what is shown.
        } catch {
            state = .failed(APIError(code: .server, message: "Ошибка на сервере"))
        }
    }
}
