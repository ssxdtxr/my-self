import Foundation

/// Where the mock server keeps each scenario's shelf between launches (`-persist`).
protocol MockStorage: Sendable {
    func load(scenario: Scenario) -> Data?
    func save(_ data: Data, scenario: Scenario)
}

/// One JSON file per scenario in a directory, by default Application Support/MockServer.
struct FileMockStorage: MockStorage {
    let directory: URL

    static var applicationSupport: FileMockStorage? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            .map { FileMockStorage(directory: $0.appendingPathComponent("MockServer", isDirectory: true)) }
    }

    func load(scenario: Scenario) -> Data? {
        try? Data(contentsOf: file(scenario))
    }

    func save(_ data: Data, scenario: Scenario) {
        // Persistence is a convenience of the mock; the in-memory shelf still works if it fails.
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: file(scenario), options: .atomic)
    }

    private func file(_ scenario: Scenario) -> URL {
        directory.appendingPathComponent("\(scenario.rawValue).json")
    }
}
