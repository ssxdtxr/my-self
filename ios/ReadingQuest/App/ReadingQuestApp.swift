import SwiftUI

@main
struct ReadingQuestApp: App {
    private let dependencies: AppDependencies
    @State private var account: Account

    init() {
        let dependencies = AppDependencies.launch()
        self.dependencies = dependencies
        _account = State(initialValue: Account.launch(offline: dependencies.api, now: dependencies.now))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.dependencies, dependencies)
                .environment(account)
                .preferredColorScheme(.light)
                .foregroundStyle(Color.ink)
        }
    }
}
