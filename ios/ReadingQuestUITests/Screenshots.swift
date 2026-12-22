import XCTest

/// Saves a simulator screenshot to `$RQ_SCREENSHOTS/<name>.png` when that variable is set, for comparing
/// screens with the canvas boards (see docs/ios.md). Pass it to xcodebuild as `TEST_RUNNER_RQ_SCREENSHOTS=<dir>`.
@MainActor
func saveScreenshot(_ name: String) {
    guard let dir = ProcessInfo.processInfo.environment["RQ_SCREENSHOTS"], !dir.isEmpty else { return }
    let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name).png")
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    try? XCUIScreen.main.screenshot().pngRepresentation.write(to: url)
}
