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

@MainActor
extension XCUIElement {
    func waitForNonExistence(timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }
}

/// The simulator's one-time «slide to type» tip covers the keyboard on its first use.
@MainActor
func dismissKeyboardTip(_ app: XCUIApplication) {
    let tip = app.buttons["Continue"]
    if tip.waitForExistence(timeout: 1.5) { tip.tap() }
}
