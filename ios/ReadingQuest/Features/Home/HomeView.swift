import SwiftUI

/// Home: where the reader is in the game. Sections follow the board «02 · Главная».
struct HomeView: View {
    /// Changes when the active «Главная» tab is tapped again: scroll back to the top.
    var scrollToTop = 0
    @Environment(\.dependencies) private var dependencies
    @State private var model: HomeModel?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 16) {
                    switch model?.state ?? .loading {
                    case let .loaded(content):
                        HomeSections(content: content)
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

    var body: some View {
        HomeTitle(today: content.today, level: content.level.number)
        LevelCard(level: content.level)
        StatsRow(stats: content.stats)
        StreakCard(streak: content.streak)
        QuestList(quests: content.quests)
        RecentBooks(books: content.recentBooks)
    }
}
