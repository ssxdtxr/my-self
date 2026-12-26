import Foundation

enum MockFailure: String, Sendable, CaseIterable {
    case network, unavailable, server
    /// The server forgot the session: the app signs out (an account's mock only makes sense with `-account mock`).
    case unauthorized
}

/// How the mock server behaves, read from launch arguments (Xcode scheme, `simctl launch`, UI tests):
/// `-scenario empty -latency 0 -fail addBook,getSummary -failWith network -failTimes 1 -failAfter 0 -persist 0
/// -now 2026-12-16`.
/// `-fail all` breaks every call. Unknown values fall back to the defaults.
struct MockConfig: Equatable, Sendable {
    var scenario: Scenario = .demo
    /// Delay of every call, ms.
    var latency = 450
    /// Calls that fail with `failWith`.
    var fail: Set<APIOperation> = []
    var failWith: MockFailure = .unavailable
    /// Only the first N calls of the `fail` operations break (`-failTimes 1`: fail once, then answer).
    var failTimes: Int?
    /// The first N calls of the `fail` operations go through, later ones break (`-failAfter 1`).
    var failAfter = 0
    /// Keep changes on disk between launches.
    var persist = true
    /// A fixed "today" for tests and screenshots; nil means the real date.
    var now: Date?
}

extension MockConfig {
    init(arguments: [String]) {
        self.init()
        let values = Self.values(in: arguments)
        if let scenario = values["scenario"].flatMap(Scenario.init(rawValue:)) {
            self.scenario = scenario
        }
        if let latency = values["latency"].flatMap(Int.init), latency >= 0 {
            self.latency = latency
        }
        if let fail = values["fail"] {
            self.fail = Set(
                fail.split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .flatMap { $0 == "all" ? APIOperation.allCases : APIOperation(rawValue: $0).map { [$0] } ?? [] }
            )
        }
        if let failWith = values["failWith"].flatMap(MockFailure.init(rawValue:)) {
            self.failWith = failWith
        }
        if let times = values["failTimes"].flatMap(Int.init), times >= 0 {
            failTimes = times
        }
        if let after = values["failAfter"].flatMap(Int.init), after >= 0 {
            failAfter = after
        }
        persist = values["persist"] != "0"
        now = values["now"].flatMap(LocalDate.date(from:))
    }

    /// `-name value` pairs; a flag at the end without a value is ignored.
    static func values(in arguments: [String]) -> [String: String] {
        var result: [String: String] = [:]
        for (index, argument) in arguments.enumerated() where argument.hasPrefix("-") && index + 1 < arguments.count {
            result[String(argument.dropFirst())] = arguments[index + 1]
        }
        return result
    }
}
