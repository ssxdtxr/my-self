import XCTest

final class ShelfUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ extra: [String] = [], scenario: String = "demo") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-scenario", scenario, "-now", "2026-12-16", "-latency", "0", "-persist", "0", "-firstLaunch", "0",
        ] + extra
        app.launch()
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, beginning text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    @MainActor
    func testTheDemoShelfAsOnTheBoard() {
        let app = launch()
        app.buttons["Полка"].tap()
        XCTAssertTrue(app.staticTexts["Моя полка"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Полка"].isSelected)
        let summary = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "9 книг · ")).firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(summary.label.hasSuffix("жанров: 3"))
        let first = element(
            app,
            beginning: "Мастер и Маргарита, Михаил Булгаков. Оценка 5 из 5. 480 страниц, классика, 16 декабря. Плюс "
        )
        XCTAssertTrue(first.exists, "one phrase for the whole card")
        saveScreenshot("shelf")
    }

    @MainActor
    func testSkeletonsWhileTheShelfLoads() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["Книжный квест"].waitForExistence(timeout: 5))
        app.terminate()
        let slow = launch(["-latency", "3000"])
        slow.buttons["Полка"].tap()
        let loading = slow.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Загружаем полку"))
            .firstMatch
        XCTAssertTrue(loading.waitForExistence(timeout: 3))
        XCTAssertTrue(slow.staticTexts["Моя полка"].exists, "the header is there from the start")
        saveScreenshot("shelf-loading")
        XCTAssertTrue(element(slow, beginning: "Мастер и Маргарита").waitForExistence(timeout: 8))
        XCTAssertFalse(loading.exists)
    }

    @MainActor
    func testABookAddedFromTheShelfComesFirst() {
        let app = launch()
        app.buttons["Полка"].tap()
        XCTAssertTrue(element(app, beginning: "Мастер и Маргарита").waitForExistence(timeout: 5))
        app.buttons["Добавить прочитанную книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
        dismissKeyboardTip(app)
        let title = app.textFields["Название книги"]
        title.tap()
        title.typeText("Дюна\n")
        app.typeText("Фрэнк Герберт\n")
        app.typeText("688")
        app.buttons["Готово"].tap()
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Поставить на полку ·")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        save.tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 4))
        let summary = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "10 книг · ")).firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        let dune = element(app, beginning: "Дюна, Фрэнк Герберт.")
        XCTAssertTrue(dune.exists)
        let bulgakov = element(app, beginning: "Мастер и Маргарита")
        XCTAssertLessThan(dune.frame.minY, bulgakov.frame.minY, "the new book comes first")
    }

    @MainActor
    func testTappingTheActiveTabScrollsUp() {
        let app = launch()
        app.buttons["Полка"].tap()
        XCTAssertTrue(app.staticTexts["Моя полка"].waitForExistence(timeout: 5))
        app.swipeUp()
        app.swipeUp()
        XCTAssertFalse(app.staticTexts["Моя полка"].isHittable)
        app.buttons["Полка"].tap()
        let header = app.staticTexts["Моя полка"]
        let deadline = Date().addingTimeInterval(3)
        while !header.isHittable, Date() < deadline {
            usleep(100_000)
        }
        XCTAssertTrue(header.isHittable)
    }

    @MainActor
    func testLargeText() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        app.buttons["Полка"].tap()
        XCTAssertTrue(app.staticTexts["Моя полка"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, beginning: "Мастер и Маргарита").waitForExistence(timeout: 5))
        saveScreenshot("shelf-large-text")
    }
}
