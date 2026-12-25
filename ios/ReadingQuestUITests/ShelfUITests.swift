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

    @MainActor
    private func search(_ app: XCUIApplication, _ text: String) {
        app.buttons["Полка"].tap()
        let field = app.textFields["Поиск по полке"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        dismissKeyboardTip(app)
        field.typeText(text)
    }

    @MainActor
    func testSearchByAuthorAsOnTheBoard() {
        let app = launch()
        search(app, "лем")
        let line = app.staticTexts["Найдено 2 из 9 · ищет по названию и автору"]
        XCTAssertTrue(line.waitForExistence(timeout: 4))
        XCTAssertTrue(element(app, beginning: "Непобедимый, Станислав Лем.").exists)
        XCTAssertTrue(element(app, beginning: "Солярис, Станислав Лем.").exists)
        XCTAssertFalse(element(app, beginning: "Мастер и Маргарита").exists)
        let summary = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "9 книг · ")).firstMatch
        XCTAssertTrue(summary.exists, "the header counts the whole shelf")
        saveScreenshot("shelf-search")

        app.buttons["Очистить поиск"].tap()
        XCTAssertTrue(element(app, beginning: "Мастер и Маргарита").waitForExistence(timeout: 3))
        XCTAssertFalse(line.exists)
    }

    @MainActor
    func testNothingFoundOffersToAddTheBook() {
        let app = launch()
        search(app, "дюна")
        XCTAssertTrue(app.staticTexts["Ничего не нашлось"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.staticTexts[
            "На полке нет книг по запросу «дюна». Если ты её прочитал, добавь сразу с этим названием."
        ].exists)
        XCTAssertTrue(app.staticTexts["Поиск идёт по названию и по автору, регистр не важен."].exists)
        app.swipeDown() // hide the keyboard
        saveScreenshot("shelf-search-empty")

        app.buttons["Добавить книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.textFields["Название книги"].value as? String, "дюна")
        app.buttons["Закрыть"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForNonExistence(timeout: 3), "no question: nothing typed")

        app.buttons["Сбросить"].tap()
        XCTAssertTrue(element(app, beginning: "Мастер и Маргарита").waitForExistence(timeout: 3))
    }

    @MainActor
    private func askToDelete(_ app: XCUIApplication, _ title: String) {
        app.buttons["Полка"].tap()
        let bin = app.buttons["Удалить «\(title)»"]
        XCTAssertTrue(bin.waitForExistence(timeout: 5))
        for _ in 0 ..< 4 where !bin.isHittable {
            app.swipeUp()
        }
        bin.tap()
    }

    @MainActor
    func testDeletingAsksThenTakesTheBookOff() {
        let app = launch()
        askToDelete(app, "Непобедимый")
        XCTAssertTrue(app.staticTexts["Убрать «Непобедимый»?"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Опыт за книгу пропадёт: −78 XP."].exists)
        saveScreenshot("shelf-delete")

        app.buttons["Отмена"].tap()
        XCTAssertTrue(app.buttons["Удалить «Непобедимый»"].exists, "the book stays")

        app.buttons["Удалить «Непобедимый»"].tap()
        app.buttons["Убрать"].tap()
        XCTAssertTrue(app.buttons["Удалить «Непобедимый»"].waitForNonExistence(timeout: 3))
        app.swipeDown()
        app.swipeDown()
        let summary = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "8 книг · ")).firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: 3))

        app.buttons["Главная"].tap()
        let books = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "8 книг")).firstMatch
        XCTAssertTrue(books.waitForExistence(timeout: 5), "the home recounted")
    }

    @MainActor
    func testAFailedDeleteKeepsTheBookWithARetry() {
        let app = launch(["-fail", "deleteBook", "-failWith", "network", "-failTimes", "1"])
        askToDelete(app, "Непобедимый")
        XCTAssertTrue(app.buttons["Убрать"].waitForExistence(timeout: 3))
        app.buttons["Убрать"].tap()
        let banner = app.staticTexts["«Непобедимый» осталась на полке"]
        XCTAssertTrue(banner.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Нет связи. Проверь интернет."].exists)
        XCTAssertTrue(app.buttons["Удалить «Непобедимый»"].exists, "the book is back")
        app.swipeDown()
        app.swipeDown()
        saveScreenshot("shelf-delete-failed")

        app.buttons["Повторить"].tap()
        XCTAssertTrue(banner.waitForNonExistence(timeout: 3))
        XCTAssertFalse(app.buttons["Удалить «Непобедимый»"].exists)
    }

    @MainActor
    func testTheEmptyShelfAsOnTheBoard() {
        let app = launch(scenario: "empty")
        app.buttons["Полка"].tap()
        XCTAssertTrue(app.staticTexts["Полка пока пустая"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Здесь соберутся все прочитанные книги"].exists)
        XCTAssertTrue(app.staticTexts[
            "Добавляй книги, которые уже прочитал, хоть за прошлые годы: дату можно выбрать."
        ].exists)
        XCTAssertFalse(app.textFields["Поиск по полке"].exists, "nothing to search")
        saveScreenshot("shelf-empty")

        app.buttons["Пример"].tap()
        XCTAssertTrue(element(app, beginning: "Мастер и Маргарита").waitForExistence(timeout: 8))
        XCTAssertTrue(app.textFields["Поиск по полке"].exists)
    }

    @MainActor
    func testAddBookFromTheEmptyShelf() {
        let app = launch(scenario: "empty")
        app.buttons["Полка"].tap()
        XCTAssertTrue(app.staticTexts["Полка пока пустая"].waitForExistence(timeout: 5))
        app.buttons["Добавить книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.textFields["Название книги"].value as? String, "", "an empty title")
    }

    @MainActor
    func testALoadErrorWithARetry() {
        let app = launch(["-fail", "listBooks", "-failWith", "network", "-failTimes", "1"])
        app.buttons["Полка"].tap()
        XCTAssertTrue(app.staticTexts["Не удалось открыть полку"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Моя полка"].exists)
        XCTAssertTrue(app.staticTexts["Нет связи. Проверь интернет."].exists)
        XCTAssertTrue(app.staticTexts["Книги никуда не делись — они хранятся на сервере."].exists)
        saveScreenshot("shelf-error")
        app.buttons["Повторить"].tap()
        XCTAssertTrue(element(app, beginning: "Мастер и Маргарита").waitForExistence(timeout: 5))
    }

    @MainActor
    func testTheTabBarHidesUnderTheKeyboard() {
        let app = launch()
        app.buttons["Полка"].tap()
        let field = app.textFields["Поиск по полке"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        let home = app.buttons["Главная"]
        XCTAssertTrue(home.isHittable)
        field.tap()
        dismissKeyboardTip(app)
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        let hidden = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: home)
        wait(for: [hidden], timeout: 3)
        saveScreenshot("shelf-keyboard")
        field.typeText("\n")
        let back = expectation(for: NSPredicate(format: "hittable == true"), evaluatedWith: home)
        wait(for: [back], timeout: 3)
    }
}
