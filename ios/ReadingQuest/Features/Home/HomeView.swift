import SwiftUI

/// Home: where the reader is in the game. Sections follow the board «02 · Главная».
struct HomeView: View {
    /// Changes when the active «Главная» tab is tapped again: scroll back to the top.
    var scrollToTop = 0
    /// Opens the add-book sheet (the empty states' buttons).
    var onAddBook: () -> Void = {}
    @Environment(\.dependencies) private var dependencies
    @State private var model: HomeModel?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    switch model?.state ?? .loading {
                    case let .loaded(content):
                        HomeSections(content: content, onAddBook: onAddBook)
                    case .loading:
                        HomeTitle(today: nil, level: nil)
                    case .failed:
                        HomeTitle(today: nil, level: nil)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .id(HomeView.top)
            }
            .onChange(of: scrollToTop) {
                withAnimation(.snappy) { proxy.scrollTo(HomeView.top, anchor: .top) }
            }
        }
        .task {
            let model = model ?? HomeModel(api: dependencies.api, now: dependencies.now)
            self.model = model
            await model.load()
        }
    }

    private static let top = "home-top"
}

private struct HomeSections: View {
    let content: HomeContent
    let onAddBook: () -> Void

    var body: some View {
        HomeTitle(today: content.today, level: content.level.number)
        LevelCard(level: content.level)
        if let start = content.start {
            NoticeCard(notice: start, icon: .quest, onAction: onAddBook)
        } else {
            StatsRow(stats: content.stats)
            if let lost = content.streakLost {
                NoticeCard(notice: lost, icon: .flame, compact: true, iconMuted: true, onAction: onAddBook)
            } else {
                StreakCard(streak: content.streak)
            }
        }
        QuestList(quests: content.quests, done: content.questsDone)
        RecentBooks(books: content.recentBooks)
    }
}
