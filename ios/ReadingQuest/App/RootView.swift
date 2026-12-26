import SwiftUI

/// The splash and the welcome on the first launch, then the app.
struct RootView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(Account.self) private var account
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
                // A new account (or none) means another server: the whole shell starts over on its API.
                AppShell(
                    addingBook: addingBook && account.generation == 0,
                    startWithExample: startWithExample && account.generation == 0
                )
                .environment(\.dependencies, apiDependencies)
                .id(account.generation)
                .transition(.opacity)
            }
        }
        .sheet(isPresented: Binding(get: { account.sheetShown }, set: { account.sheetShown = $0 })) {
            AccountSheet()
        }
    }

    @MainActor private var apiDependencies: AppDependencies {
        var dependencies = dependencies
        dependencies.api = account.api
        return dependencies
    }

    private func finishWelcome(addingBook: Bool = false, example: Bool = false) {
        dependencies.firstLaunch.welcomeDone = true
        self.addingBook = addingBook
        startWithExample = example
        withAnimation(.easeInOut(duration: 0.35)) { screen = .app }
    }
}
