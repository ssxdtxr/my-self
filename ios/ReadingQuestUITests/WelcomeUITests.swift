import XCTest

final class WelcomeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ extra: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-scenario", "empty", "-now", "2026-12-16", "-latency", "0", "-persist", "0"] + extra
        app.launch()
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    @MainActor
    func testFirstLaunchShowsTheWelcomeAndAddFirstBookOpensTheSheet() {
        let app = launch(["-firstLaunch", "1"])
        XCTAssertTrue(element(app, label: "Книжный квест").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Записывай прочитанные книги и прокачивай себя как читателя."].exists)
        XCTAssertTrue(element(app, label: "Добавляй прочитанное. За каждую книгу — опыт и новый уровень.").exists)
        XCTAssertTrue(
            element(app, label: "Собирай авторов. Каждая книга автора повышает редкость его карточки.")
                .exists
        )
        XCTAssertTrue(element(app, label: "Держи серию. Книга каждую неделю, квесты и достижения.").exists)
        XCTAssertFalse(app.buttons["Главная"].exists, "no tab bar on the welcome")
        saveScreenshot("welcome")

        app.buttons["Добавить первую книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новая книга"].waitForExistence(timeout: 3))
        app.buttons["Закрыть"].tap()
        XCTAssertTrue(app.buttons["Главная"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Начни свой квест"].exists)

        app.terminate()
        let again = launch([])
        XCTAssertTrue(again.buttons["Главная"].waitForExistence(timeout: 5), "the welcome is done")
        XCTAssertFalse(again.buttons["Добавить первую книгу"].exists)
    }

    @MainActor
    func testClosingTheAppOnTheWelcomeShowsItAgain() {
        let app = launch(["-firstLaunch", "1"])
        XCTAssertTrue(app.buttons["Добавить первую книгу"].waitForExistence(timeout: 5))
        app.terminate()
        let again = launch([])
        XCTAssertTrue(again.buttons["Добавить первую книгу"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testWelcomeAtTheLargestText() {
        let app = launch([
            "-firstLaunch",
            "1",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXL",
        ])
        XCTAssertTrue(element(app, label: "Книжный квест").waitForExistence(timeout: 5))
        saveScreenshot("welcome-accessibility-xl")
        app.swipeUp()
        saveScreenshot("welcome-accessibility-xl-2")
        XCTAssertTrue(app.buttons["Добавить первую книгу"].isHittable)
    }
}
