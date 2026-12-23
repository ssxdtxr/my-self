import SwiftUI

/// The app frame: the current section over the orb background, the tab bar and the "add book" sheet.
struct AppShell: View {
    @State private var selection: AppTab = .home
    @State private var isAddingBook = false
    @State private var homeScrollToTop = 0

    var body: some View {
        section
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { OrbBackground() }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                TabBar(selection: $selection, onReselect: reselect) { isAddingBook = true }
            }
            .sheet(isPresented: $isAddingBook) {
                AddBookPlaceholderSheet()
            }
    }

    private func reselect(_ tab: AppTab) {
        if tab == .home { homeScrollToTop += 1 }
    }

    @ViewBuilder private var section: some View {
        switch selection {
        case .home:
            HomeView(scrollToTop: homeScrollToTop) { isAddingBook = true }
        case .shelf, .authors, .awards:
            ComingSoonView(tab: selection) { selection = .home }
        }
    }
}
