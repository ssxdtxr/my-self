import SwiftUI

/// The welcome on the first launch, then the app.
struct RootView: View {
    @Environment(\.dependencies) private var dependencies
    @State private var screen: LaunchScreen?
    @State private var addingBook = false

    var body: some View {
        ZStack {
            switch screen ?? dependencies.firstLaunch.initialScreen {
            case .welcome:
                WelcomeView(onAddFirstBook: addFirstBook)
                    .transition(.opacity)
            case .app:
                AppShell(addingBook: addingBook)
                    .transition(.opacity)
            }
        }
    }

    private func addFirstBook() {
        dependencies.firstLaunch.welcomeDone = true
        addingBook = true
        withAnimation(.easeInOut(duration: 0.35)) { screen = .app }
    }
}
