import SwiftUI

/// The app frame: the current section over the orb background, the tab bar and the "add book" sheet.
struct AppShell: View {
    @State private var selection: AppTab = .home
    @State private var isAddingBook: Bool
    @State private var homeScrollToTop = 0
    /// Bumped when a book was saved: the home loads the new summary.
    @State private var homeReload = 0
    private let startWithExample: Bool

    /// After the welcome: `addingBook` opens with the add-book sheet up, `startWithExample` loads the example.
    init(addingBook: Bool = false, startWithExample: Bool = false) {
        _isAddingBook = State(initialValue: addingBook)
        self.startWithExample = startWithExample
    }

    var body: some View {
        section
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { OrbBackground() }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                TabBar(selection: $selection, onReselect: reselect) { isAddingBook = true }
            }
            .sheet(isPresented: $isAddingBook) {
                AddBookSheet { _ in homeReload += 1 }
            }
    }

    private func reselect(_ tab: AppTab) {
        if tab == .home { homeScrollToTop += 1 }
    }

    @ViewBuilder private var section: some View {
        switch selection {
        case .home:
            HomeView(
                scrollToTop: homeScrollToTop,
                reload: homeReload,
                onAddBook: { isAddingBook = true },
                startWithExample: startWithExample
            )
        case .shelf, .authors, .awards:
            ComingSoonView(tab: selection) { selection = .home }
        }
    }
}
