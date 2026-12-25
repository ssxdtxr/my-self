import SwiftUI

/// The app frame: the current section over the orb background, the tab bar and the "add book" sheet.
struct AppShell: View {
    @State private var selection: AppTab = .home
    /// The add-book sheet is up; it carries the title to start with.
    @State private var newBook: NewBookRequest?
    @State private var homeScrollToTop = 0
    /// Bumped when a book was saved: the home loads the new summary.
    @State private var homeReload = 0
    @State private var shelfScrollToTop = 0
    /// Bumped when the books changed: the shelf loads them again.
    @State private var shelfReload = 0
    @State private var authorsScrollToTop = 0
    /// Bumped when the books changed: the collection loads its cards again.
    @State private var authorsReload = 0
    @State private var awardsScrollToTop = 0
    /// Bumped when the books changed: the medals load again.
    @State private var awardsReload = 0
    /// The reward card over the screen after a book was saved.
    @State private var reward: RewardContent?
    /// The keyboard is up: the tab bar hides under it instead of riding on top.
    @State private var keyboardShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let startWithExample: Bool

    /// After the welcome: `addingBook` opens with the add-book sheet up, `startWithExample` loads the example.
    init(addingBook: Bool = false, startWithExample: Bool = false) {
        _newBook = State(initialValue: addingBook ? NewBookRequest() : nil)
        self.startWithExample = startWithExample
    }

    var body: some View {
        section
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { OrbBackground() }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                // Under the add-book sheet the bar stays: changing the shell then loses the sheet's keyboard toolbar.
                if !keyboardShown || newBook != nil {
                    TabBar(selection: $selection, onReselect: reselect) { addBook() }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                if newBook == nil { keyboardShown = true }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                keyboardShown = false
            }
            .sheet(item: $newBook) { request in
                AddBookSheet(title: request.title) { result in
                    homeReload += 1
                    shelfReload += 1
                    authorsReload += 1
                    awardsReload += 1
                    showReward(RewardContent(result.reward))
                }
            }
            .overlay(alignment: .top) {
                if let reward {
                    RewardToast(content: reward) { hideReward() }
                        .padding(.horizontal, 18)
                        .padding(.top, 8)
                        .transition(
                            reduceMotion
                                ? .opacity
                                : .move(edge: .top).combined(with: .opacity)
                        )
                        .zIndex(2)
                }
            }
    }

    private func addBook(title: String = "") {
        newBook = NewBookRequest(title: title)
    }

    private func showReward(_ content: RewardContent) {
        // The sheet is going down; the card springs in as it leaves.
        withAnimation(
            reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.55, dampingFraction: 0.7)
                .delay(0.3)
        ) {
            reward = content
        }
    }

    private func hideReward() {
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeIn(duration: 0.3)) { reward = nil }
    }

    private func reselect(_ tab: AppTab) {
        switch tab {
        case .home: homeScrollToTop += 1
        case .shelf: shelfScrollToTop += 1
        case .authors: authorsScrollToTop += 1
        case .awards: awardsScrollToTop += 1
        }
    }

    @ViewBuilder private var section: some View {
        switch selection {
        case .home:
            HomeView(
                scrollToTop: homeScrollToTop,
                reload: homeReload,
                onAddBook: { addBook() },
                startWithExample: startWithExample
            )
        case .shelf:
            ShelfView(
                scrollToTop: shelfScrollToTop, reload: shelfReload, onAddBook: addBook,
                onBooksChanged: {
                    homeReload += 1
                    authorsReload += 1
                    awardsReload += 1
                }
            )
        case .authors:
            AuthorsView(scrollToTop: authorsScrollToTop, reload: authorsReload, onAddBook: { addBook() })
        case .awards:
            AwardsView(scrollToTop: awardsScrollToTop, reload: awardsReload, onAddBook: { addBook() })
        }
    }
}

/// Opening the add-book sheet: each request is a new sheet, with the title from the shelf's empty search.
struct NewBookRequest: Identifiable {
    let id = UUID()
    var title = ""
}
