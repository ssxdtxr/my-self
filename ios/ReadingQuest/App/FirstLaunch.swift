import Foundation

/// The screen the app opens with.
enum LaunchScreen: Equatable {
    case welcome, app
}

/// First-launch flags kept on the device (`UserDefaults`): the state of this install, not reader data,
/// so not through the API. `-firstLaunch 1` resets them, `-firstLaunch 0` marks them done.
struct FirstLaunchStore: Sendable {
    /// A separate defaults suite for tests and previews; nil is the app's standard defaults.
    var suiteName: String?

    private var defaults: UserDefaults {
        suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }

    var welcomeDone: Bool {
        get { defaults.bool(forKey: Key.welcomeDone) }
        nonmutating set { defaults.set(newValue, forKey: Key.welcomeDone) }
    }

    var splashShown: Bool {
        get { defaults.bool(forKey: Key.splashShown) }
        nonmutating set { defaults.set(newValue, forKey: Key.splashShown) }
    }

    var initialScreen: LaunchScreen {
        welcomeDone ? .app : .welcome
    }

    /// The `-firstLaunch` launch argument: "1" behaves as a fresh install, "0" as one that went through it.
    func apply(argument: String?) {
        switch argument {
        case "1":
            welcomeDone = false
            splashShown = false
        case "0":
            welcomeDone = true
            splashShown = true
        default:
            break
        }
    }

    private enum Key {
        static let welcomeDone = "firstLaunch.welcomeDone"
        static let splashShown = "firstLaunch.splashShown"
    }
}
