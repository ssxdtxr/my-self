import XCTest

final class ShellUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-firstLaunch", "0"]
        app.launch()
        return app
    }

    @MainActor
    func testOpensOnHomeWithTabBar() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["Книжный квест"].waitForExistence(timeout: 5))
        for label in ["Главная", "Полка", "Авторы", "Награды", "Добавить прочитанную книгу"] {
            XCTAssertTrue(app.buttons[label].exists, "нет кнопки «\(label)»")
        }
        XCTAssertTrue(app.buttons["Главная"].isSelected)
        XCTAssertFalse(app.buttons["Награды"].isSelected)
        saveScreenshot("home")
    }

    @MainActor
    func testSectionPlaceholdersReturnHome() {
        let app = launch()
        for section in ["Полка", "Авторы", "Награды"] {
            app.buttons[section].tap()
            XCTAssertTrue(app.staticTexts[section].waitForExistence(timeout: 2))
            XCTAssertTrue(app.staticTexts["Скоро здесь появится"].exists)
            XCTAssertTrue(app.buttons[section].isSelected)
            saveScreenshot("placeholder-\(section)")
            XCTAssertFalse(app.buttons["Главная"].isSelected)

            app.buttons["На главную"].tap()
            XCTAssertTrue(app.buttons["Главная"].isSelected)
            XCTAssertTrue(app.staticTexts["Книжный квест"].exists)
        }
    }

    @MainActor
    func testAddButtonOpensSheetThatCloses() {
        let app = launch()
        app.buttons["Авторы"].tap()
        app.buttons["Добавить прочитанную книгу"].tap()
        let message = app.staticTexts["Скоро здесь можно будет добавить книгу"]
        XCTAssertTrue(message.waitForExistence(timeout: 2))
        sleep(1) // let the sheet settle before the screenshot
        saveScreenshot("add-sheet")

        app.buttons["Закрыть"].tap()
        XCTAssertTrue(message.waitForNonExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Авторы"].isSelected)

        app.buttons["Добавить прочитанную книгу"].tap()
        XCTAssertTrue(message.waitForExistence(timeout: 2))
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(message.waitForNonExistence(timeout: 2))
    }
}

@MainActor
private extension XCUIElement {
    func waitForNonExistence(timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate(format: "exists == false")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
    }
}
