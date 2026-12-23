import Foundation
import SwiftUI

/// What the app runs against. Today: the mock server configured by launch arguments (docs/ios.md).
struct AppDependencies: Sendable {
    var api: any QuestAPI
    /// "Today" for dates on screen: `-now` when given, otherwise the real date.
    var now: @Sendable () -> Date
    /// Whether the welcome (and splash) were shown on this device.
    var firstLaunch: FirstLaunchStore

    static func launch(
        arguments: [String] = ProcessInfo.processInfo.arguments,
        firstLaunchSuite: String? = nil
    ) -> AppDependencies {
        let config = MockConfig(arguments: arguments)
        let fixed = config.now
        let now: @Sendable () -> Date = { fixed ?? Date() }
        let firstLaunch = FirstLaunchStore(suiteName: firstLaunchSuite)
        firstLaunch.apply(argument: MockConfig.values(in: arguments)["firstLaunch"])
        return AppDependencies(
            api: MockQuestServer(config: config, now: now, storage: FileMockStorage.applicationSupport),
            now: now,
            firstLaunch: firstLaunch
        )
    }
}

private struct AppDependenciesKey: EnvironmentKey {
    static let defaultValue = AppDependencies.launch(
        arguments: ["-persist", "0", "-latency", "0"],
        firstLaunchSuite: "ReadingQuest.preview"
    )
}

extension EnvironmentValues {
    var dependencies: AppDependencies {
        get { self[AppDependenciesKey.self] }
        set { self[AppDependenciesKey.self] = newValue }
    }
}
