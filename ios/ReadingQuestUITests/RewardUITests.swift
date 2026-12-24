import XCTest

final class RewardUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(scenario: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-scenario", scenario, "-now", "2026-12-16", "-latency", "0", "-persist", "0", "-firstLaunch", "0",
        ]
        app.launch()
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    @MainActor
    private func addDune(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Добавить прочитанную книгу"].waitForExistence(timeout: 5))
        app.buttons["Добавить прочитанную книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
        dismissKeyboardTip(app)
        let title = app.textFields["Название книги"]
        XCTAssertTrue(title.waitForExistence(timeout: 2))
        title.tap()
        title.typeText("Дюна\n")
        app.typeText("Фрэнк Герберт\n")
        app.typeText("688")
        app.buttons["Готово"].tap()
        app.datePickers["Дочитал(а)"].tap()
        let day = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "15 декабря")).firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 3))
        day.tap()
        app.staticTexts["Новый трофей"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Поставить на полку ·")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        save.tap()
    }

    @MainActor
    func testANewLevelAsOnTheBoard() {
        let app = launch(scenario: "demo")
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 5))
        addDune(app)
        let card = element(
            app, label: "Плюс 296 XP. Уровень 6 — Мудрец! Достижение: Книжный червь. Новый автор в коллекции"
        )
        XCTAssertTrue(card.waitForExistence(timeout: 4))
        saveScreenshot("reward")
        XCTAssertTrue(element(app, label: "10 книг").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Мудрец"].exists)
        XCTAssertTrue(card.waitForNonExistence(timeout: 6), "the card leaves by itself")
        saveScreenshot("reward-home-after")
    }

    @MainActor
    func testTheFirstBookAndATapToClose() {
        let app = launch(scenario: "empty")
        addDune(app)
        let card = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Плюс 256 XP. Достижение: Первая страница")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 4))
        XCTAssertTrue((card.label as NSString).contains("Новый автор в коллекции"))
        XCTAssertFalse((card.label as NSString).contains("Уровень"), "no new level")
        card.tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 2))
    }
}
