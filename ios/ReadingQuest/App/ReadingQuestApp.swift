import SwiftUI

@main
struct ReadingQuestApp: App {
    var body: some Scene {
        WindowGroup {
            AppShell()
                .preferredColorScheme(.light)
                .foregroundStyle(Color.ink)
        }
    }
}
