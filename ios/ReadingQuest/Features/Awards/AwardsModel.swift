import Foundation
import Observation

/// State of the awards screen: loads the medals and turns them into `AwardsContent`.
@MainActor
@Observable
final class AwardsModel {
    enum State: Equatable {
        case loading
        case loaded(AwardsContent)
        case failed(APIError)
    }

    private(set) var state: State = .loading
    /// «Повторить» on the load error is in flight.
    private(set) var isRetrying = false

    var content: AwardsContent? {
        if case let .loaded(content) = state { return content }
        return nil
    }

    private let api: any QuestAPI

    init(api: any QuestAPI) {
        self.api = api
    }

    func load() async {
        do {
            state = try await .loaded(AwardsContent(achievements: api.listAchievements()))
        } catch is CancellationError {
            // The screen went away; keep what is shown.
        } catch {
            state = .failed(error as? APIError ?? APIError(code: .server, message: "Ошибка на сервере"))
        }
    }

    /// After a book was added or removed: the medals stay on screen during the request and on failure.
    func refresh() async {
        guard case .loaded = state else { return await load() }
        if let achievements = try? await api.listAchievements() {
            state = .loaded(AwardsContent(achievements: achievements))
        }
    }

    func retry() async {
        isRetrying = true
        defer { isRetrying = false }
        await load()
    }
}
