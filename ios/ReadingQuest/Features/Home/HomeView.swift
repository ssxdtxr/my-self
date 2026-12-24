import SwiftUI

/// Home: where the reader is in the game. Sections follow the board «02 · Главная».
struct HomeView: View {
    /// Changes when the active «Главная» tab is tapped again: scroll back to the top.
    var scrollToTop = 0
    /// Changes when a book was saved: load the new summary, keeping the old one on screen meanwhile.
    var reload = 0
    /// Opens the add-book sheet (the empty states' buttons).
    var onAddBook: () -> Void = {}
    /// Start with loading the example (after «Посмотреть на примере» on the welcome).
    var startWithExample = false
    @Environment(\.dependencies) private var dependencies
    @State private var model: HomeModel?
    @AccessibilityFocusState private var titleFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    switch model?.state ?? .loading {
                    case let .loaded(content):
                        HomeSections(
                            content: content,
                            titleFocus: $titleFocused,
                            refreshError: model?.refreshError != nil,
                            isRefreshing: model?.isRefreshing ?? false,
                            onRetryRefresh: { Task { await model?.refresh() } },
                            onAddBook: onAddBook,
                            onExample: { Task { await model?.loadExample() } }
                        )
                    case .loading:
                        HomeTitle(today: Format.today(dependencies.now()), level: nil, loading: true)
                        HomeSkeleton(accessibilityLabel: "Загружаем прогресс", showsHeader: false)
                    case .loadingExample:
                        HomeSkeleton(accessibilityLabel: "Загружаем пример полки", message: "Загружаем пример…")
                    case let .failed(error):
                        HomeTitle(today: Format.today(dependencies.now()), level: nil)
                        HomeErrorView(
                            content: HomeErrorContent(error: error),
                            isRetrying: model?.isRetrying ?? false,
                            onRetry: retry
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .id(HomeView.top)
            }
            .refreshable {
                // SwiftUI cancels the refresh task when the content redraws mid-request; run it on its own.
                let model = model
                await Task { await model?.refresh() }.value
            }
            .onChange(of: reload) {
                Task {
                    await model?.refresh()
                    // Back from the sheet, VoiceOver lands on «Книжный квест».
                    titleFocused = true
                }
            }
            .onChange(of: scrollToTop) {
                withAnimation(.snappy) { proxy.scrollTo(HomeView.top, anchor: .top) }
            }
        }
        .alert(
            ExampleErrorContent.title,
            isPresented: Binding(
                get: { model?.exampleError != nil },
                set: { shown in if !shown { model?.dismissExampleError() } }
            ),
            presenting: model?.exampleError
        ) { _ in
            Button("Повторить") { Task { await model?.loadExample() } }
            Button("Отмена", role: .cancel) { model?.dismissExampleError() }
        } message: { error in
            Text(error.message)
        }
        .task {
            let model = model ?? HomeModel(api: dependencies.api, now: dependencies.now)
            self.model = model
            if startWithExample {
                await model.loadExample()
            } else {
                await model.load()
            }
        }
    }

    @MainActor private func retry() {
        Task {
            await model?.retry()
            // After a successful retry VoiceOver lands on «Книжный квест».
            if model?.content != nil { titleFocused = true }
        }
    }

    private static let top = "home-top"
}

private struct HomeSections: View {
    let content: HomeContent
    let titleFocus: AccessibilityFocusState<Bool>.Binding
    let refreshError: Bool
    let isRefreshing: Bool
    let onRetryRefresh: () -> Void
    let onAddBook: () -> Void
    let onExample: () -> Void

    var body: some View {
        HomeTitle(today: content.today, level: content.level.number)
            .accessibilityFocused(titleFocus)
        if refreshError {
            RefreshFailedBanner(isRefreshing: isRefreshing, onRetry: onRetryRefresh)
        }
        LevelCard(level: content.level).cascade(0)
        if let start = content.start {
            NoticeCard(notice: start, icon: .quest, onAction: onAddBook, onSecondaryAction: onExample).cascade(1)
        } else {
            StatsRow(stats: content.stats).cascade(1)
            if let lost = content.streakLost {
                NoticeCard(notice: lost, icon: .flame, compact: true, iconMuted: true, onAction: onAddBook)
                    .cascade(2)
            } else {
                StreakCard(streak: content.streak).cascade(2)
            }
        }
        QuestList(quests: content.quests, done: content.questsDone).cascade(3)
        RecentBooks(books: content.recentBooks).cascade(4)
    }
}
