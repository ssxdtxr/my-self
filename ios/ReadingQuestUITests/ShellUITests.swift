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
        for section in ["Авторы", "Награды"] {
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
        let title = app.staticTexts["Новый трофей"]
        XCTAssertTrue(title.waitForExistence(timeout: 2))
        dismissKeyboardTip(app)

        app.buttons["Закрыть"].tap()
        let selected = NSPredicate(format: "isSelected == true")
        let tab = expectation(for: selected, evaluatedWith: app.buttons["Авторы"])
        wait(for: [tab], timeout: 2) // the tab bar settles once the sheet is gone
        XCTAssertTrue(app.buttons["Авторы"].isSelected)

        app.buttons["Добавить прочитанную книгу"].tap()
        XCTAssertTrue(title.waitForExistence(timeout: 2))
        // Drag the sheet by its top edge down off the screen.
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        XCTAssertTrue(title.waitForNonExistence(timeout: 3))
    }
}
