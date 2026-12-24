import SwiftUI

/// The splash and the welcome on the first launch, then the app.
struct RootView: View {
    @Environment(\.dependencies) private var dependencies
    @State private var screen: LaunchScreen?
    @State private var addingBook = false
    @State private var startWithExample = false

    var body: some View {
        ZStack {
            switch screen ?? dependencies.firstLaunch.initialScreen {
            case .splash:
                // The welcome mounts once the splash has closed, so its own entrance plays in view.
                SplashView {
                    dependencies.firstLaunch.splashShown = true
                    screen = .welcome
                }
                .background { OrbBackground() }
            case .welcome:
                WelcomeView(
                    onAddFirstBook: { finishWelcome(addingBook: true) },
                    onSeeExample: { finishWelcome(example: true) }
                )
                .transition(.opacity)
            case .app:
                AppShell(addingBook: addingBook, startWithExample: startWithExample)
                    .transition(.opacity)
            }
        }
    }

    private func finishWelcome(addingBook: Bool = false, example: Bool = false) {
        dependencies.firstLaunch.welcomeDone = true
        self.addingBook = addingBook
        startWithExample = example
        withAnimation(.easeInOut(duration: 0.35)) { screen = .app }
    }
}
