import XCTest

final class AddBookUITests: XCTestCase {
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
    private func element(_ app: XCUIApplication, label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    /// «Поставить на полку», with or without «· +N XP».
    @MainActor
    private func saveButton(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Поставить на полку")).firstMatch
    }

    @MainActor
    private func openForm(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["Добавить прочитанную книгу"].waitForExistence(timeout: 5))
        app.buttons["Добавить прочитанную книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
        dismissKeyboardTip(app)
    }

    @MainActor
    private func fillDune(_ app: XCUIApplication) {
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
    }

    @MainActor
    func testTheFormOpensWithDefaultsAndTheTitleFocused() {
        let app = launch()
        openForm(app)
        for field in ["Название книги", "Автор", "Страниц"] {
            XCTAssertTrue(app.textFields[field].exists, "нет поля «\(field)»")
        }
        let title = app.textFields["Название книги"]
        let focused = NSPredicate(format: "hasKeyboardFocus == true")
        wait(for: [expectation(for: focused, evaluatedWith: title)], timeout: 3)
        XCTAssertTrue(app.buttons["Фантастика"].isSelected)
        XCTAssertFalse(app.buttons["Поэзия"].isSelected)
        let rating = app.otherElements["Оценка"]
        XCTAssertEqual(rating.value as? String, "4 из 5", "\(rating.debugDescription)")
        XCTAssertTrue(app.datePickers["Дочитал(а)"].exists)
        XCTAssertFalse(saveButton(app).isEnabled, "nothing typed yet")
        saveScreenshot("add-form")

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.13)).tap() // an empty spot hides the keyboard
        // The adjustable action is VoiceOver-only (unit-tested); a finger taps the fifth star.
        rating.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertEqual(rating.value as? String, "5 из 5")
        app.buttons["Поэзия"].tap()
        XCTAssertTrue(app.buttons["Поэзия"].isSelected)
        XCTAssertFalse(app.buttons["Фантастика"].isSelected)
    }

    @MainActor
    func testSavingABookPutsItOnTheHome() {
        let app = launch(["-latency", "4000"])
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 10))
        openForm(app)
        fillDune(app)
        let save = saveButton(app)
        XCTAssertTrue(save.isEnabled)
        saveScreenshot("add-form-filled")
        save.tap()
        let saving = app.buttons["Ставим на полку…"]
        XCTAssertTrue(saving.waitForExistence(timeout: 3))
        let close = app.buttons["Закрыть"]
        XCTAssertFalse(close.isEnabled, "closing is blocked while saving: \(app.buttons.debugDescription)")
        saveScreenshot("add-saving")

        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 8))
        XCTAssertTrue(element(app, label: "10 книг").waitForExistence(timeout: 10))
        let recent = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Дюна"))
            .firstMatch
        XCTAssertTrue(recent.exists, "the new book is first in «Последние трофеи»")
    }

    @MainActor
    func testTheFirstBookFromTheEmptyHome() {
        let app = launch(scenario: "empty")
        XCTAssertTrue(app.buttons["Добавить книгу"].waitForExistence(timeout: 5))
        app.buttons["Добавить книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
        dismissKeyboardTip(app)
        fillDune(app)
        saveButton(app).tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(element(app, label: "1 книга").waitForExistence(timeout: 5))
    }

    @MainActor
    func testLargeTextStacksTheFields() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        openForm(app)
        sleep(1)
        saveScreenshot("add-form-accessibility-xl")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap() // an empty spot hides the keyboard
        app.swipeUp()
        XCTAssertTrue(app.buttons["Поэзия"].isHittable)
        app.swipeUp()
        XCTAssertTrue(saveButton(app).isHittable)
        saveScreenshot("add-form-accessibility-xl-2")
    }

    @MainActor
    func testTheButtonShowsTheXPOfDuneAsOnTheBoard() {
        let app = launch()
        openForm(app)
        fillDune(app)
        XCTAssertTrue(app.buttons["Поставить на полку · +296 XP"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Новый автор! Откроется карточка в коллекции"].exists)
        saveScreenshot("add-form-preview")
    }

    @MainActor
    func testAKnownAuthorGetsNoHint() {
        let app = launch()
        openForm(app)
        let title = app.textFields["Название книги"]
        title.tap()
        title.typeText("Эдем\n")
        app.typeText("Станислав Лем\n")
        app.typeText("80")
        app.buttons["Готово"].tap()
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Поставить на полку ·")).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Новый автор! Откроется карточка в коллекции"].exists)
    }

    @MainActor
    func testWithoutThePreviewTheBookStillSaves() {
        let app = launch(["-fail", "previewBook"])
        openForm(app)
        fillDune(app)
        sleep(1)
        XCTAssertTrue(app.buttons["Поставить на полку"].exists, "no number when the preview fails")
        app.buttons["Поставить на полку"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(element(app, label: "10 книг").waitForExistence(timeout: 5))
    }

    @MainActor
    func testANetworkErrorKeepsTheFormAndOffersARetry() {
        let app = launch(["-fail", "addBook", "-failWith", "network"])
        openForm(app)
        fillDune(app)
        XCTAssertTrue(app.buttons["Поставить на полку · +296 XP"].waitForExistence(timeout: 3))
        app.buttons["Поставить на полку · +296 XP"].tap()
        let block = element(
            app,
            label: "Книга не сохранилась, Нет связи. Проверь интернет. Всё, что ты ввёл, на месте."
        )
        XCTAssertTrue(block.waitForExistence(timeout: 3))
        XCTAssertEqual(app.textFields["Название книги"].value as? String, "Дюна")
        XCTAssertTrue(app.buttons["Повторить сохранение"].exists)
        saveScreenshot("add-save-failed")
    }

    @MainActor
    func testRetryAfterAServerErrorSaves() {
        let app = launch(["-fail", "addBook", "-failWith", "server", "-failTimes", "1"])
        openForm(app)
        fillDune(app)
        XCTAssertTrue(app.buttons["Поставить на полку · +296 XP"].waitForExistence(timeout: 3))
        app.buttons["Поставить на полку · +296 XP"].tap()
        let block = element(app, label: "Книга не сохранилась, Сервер не ответил. Всё, что ты ввёл, на месте.")
        XCTAssertTrue(block.waitForExistence(timeout: 3))
        app.buttons["Повторить сохранение"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(element(app, label: "10 книг").waitForExistence(timeout: 5))
    }

    @MainActor
    func testAValidationErrorShowsTheServerText() {
        let app = launch()
        openForm(app)
        let title = app.textFields["Название книги"]
        title.tap()
        title.typeText("Дюна\n")
        app.typeText("Фрэнк Герберт\n")
        app.typeText("20000")
        app.buttons["Готово"].tap()
        saveButton(app).tap()
        let block = element(app, label: "Книга не сохранилась, Страниц: от 1 до 10 000")
        XCTAssertTrue(block.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Повторить сохранение"].exists, "nothing to retry: fix the field")
        app.textFields["Страниц"].tap()
        app.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(block.waitForNonExistence(timeout: 2), "the block goes once the field changes")
    }

    @MainActor
    private func typeTitle(_ app: XCUIApplication) {
        let title = app.textFields["Название книги"]
        XCTAssertTrue(title.waitForExistence(timeout: 2))
        title.tap()
        title.typeText("Дюна")
    }

    @MainActor
    func testClosingAFilledFormAsksFirst() {
        let app = launch()
        openForm(app)
        typeTitle(app)
        app.buttons["Закрыть"].tap()
        let dialog = app.staticTexts["Не сохранять книгу?"]
        XCTAssertTrue(dialog.waitForExistence(timeout: 2))
        saveScreenshot("add-discard")
        app.buttons["Продолжить"].tap()
        XCTAssertTrue(dialog.waitForNonExistence(timeout: 2))
        XCTAssertEqual(app.textFields["Название книги"].value as? String, "Дюна", "the form stays as it was")

        app.buttons["Закрыть"].tap()
        XCTAssertTrue(dialog.waitForExistence(timeout: 2))
        app.buttons["Не сохранять"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 3))
    }

    @MainActor
    func testSwipingAFilledFormDownAsksAndKeepsIt() {
        let app = launch()
        openForm(app)
        typeTitle(app)
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)))
        XCTAssertTrue(app.staticTexts["Не сохранять книгу?"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Новый трофей"].exists, "the sheet did not go")
        app.buttons["Не сохранять"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 3))
    }

    @MainActor
    func testAnEmptyFormClosesWithoutAQuestion() {
        let app = launch()
        openForm(app)
        app.buttons["Закрыть"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Не сохранять книгу?"].exists)
    }
}
