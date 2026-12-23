import SwiftUI

@main
struct ReadingQuestApp: App {
    private let dependencies = AppDependencies.launch()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.dependencies, dependencies)
                .preferredColorScheme(.light)
                .foregroundStyle(Color.ink)
        }
    }
}
