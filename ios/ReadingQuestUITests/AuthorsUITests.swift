import XCTest

final class AuthorsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func launch(_ extra: [String] = [], scenario: String = "demo") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-scenario", scenario, "-now", "2026-12-16", "-latency", "0", "-persist", "0", "-firstLaunch", "0",
        ] + extra
        app.launch()
        return app
    }

    @MainActor
    func element(_ app: XCUIApplication, beginning text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    @MainActor
    func testTheDemoCollectionAsOnTheBoard() {
        let app = launch()
        app.buttons["Авторы"].tap()
        XCTAssertTrue(app.staticTexts["Коллекция авторов"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[
            "Каждая новая книга автора повышает редкость карточки: 2 — редкая, 3 — эпическая, 5 — легендарная."
        ].exists)
        let first = element(app, beginning: "Аркадий и Борис Стругацкие. Эпическая карточка, 3 книги.")
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertTrue(first.label.hasSuffix("До «Легендарная» ещё 2 книги"))
        XCTAssertTrue(element(app, beginning: "Станислав Лем. Редкая карточка, 2 книги.").exists)
        sleep(1) // let the cards settle for the picture
        saveScreenshot("authors")
    }

    @MainActor
    func testSkeletonsWhileTheCollectionLoads() {
        let app = launch(["-latency", "3000"])
        app.buttons["Авторы"].tap()
        let loading = app.descendants(matching: .any).matching(NSPredicate(
            format: "label == %@",
            "Загружаем коллекцию"
        ))
        .firstMatch
        XCTAssertTrue(loading.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Коллекция авторов"].exists)
        saveScreenshot("authors-loading")
        XCTAssertTrue(element(app, beginning: "Аркадий и Борис Стругацкие").waitForExistence(timeout: 10))
    }

    @MainActor
    func testANewAuthorsBookAddsTheirCard() {
        let app = launch()
        app.buttons["Авторы"].tap()
        XCTAssertTrue(element(app, beginning: "Аркадий и Борис Стругацкие").waitForExistence(timeout: 5))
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
        let dune = element(app, beginning: "Фрэнк Герберт. Обычная карточка, 1 книга.")
        for _ in 0 ..< 3 where !dune.exists {
            app.swipeUp()
        }
        XCTAssertTrue(dune.waitForExistence(timeout: 5))
    }

    @MainActor
    func testTappingTheActiveTabScrollsUp() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        app.buttons["Авторы"].tap()
        let header = app.staticTexts["Коллекция авторов"]
        XCTAssertTrue(header.waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, beginning: "Аркадий и Борис Стругацкие").waitForExistence(timeout: 5))
        saveScreenshot("authors-large-text")
        app.swipeUp()
        app.swipeUp()
        XCTAssertFalse(header.isHittable)
        app.buttons["Авторы"].tap()
        let deadline = Date().addingTimeInterval(3)
        while !header.isHittable, Date() < deadline {
            usleep(100_000)
        }
        XCTAssertTrue(header.isHittable)
    }

    @MainActor
    func testTheCardsFlipIn() {
        let app = launch()
        app.buttons["Авторы"].tap()
        XCTAssertTrue(app.staticTexts["Коллекция авторов"].waitForExistence(timeout: 5))
        usleep(150_000)
        saveScreenshot("authors-flip")
        XCTAssertTrue(element(app, beginning: "Аркадий и Борис Стругацкие").waitForExistence(timeout: 5))
    }

    @MainActor
    func testTheEmptyCollectionAsOnTheBoard() {
        let app = launch(scenario: "empty")
        app.buttons["Авторы"].tap()
        XCTAssertTrue(app.staticTexts["Коллекция ждёт первую карточку"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Новый автор сразу приносит +40 XP бонусом."].exists)
        for item in [
            "Обычная: 1 книга автора",
            "Редкая: 2 книги автора",
            "Эпическая: 3 книги автора",
            "Легендарная: 5 книг автора",
        ] {
            XCTAssertTrue(app.descendants(matching: .any)[item].exists, item)
        }
        saveScreenshot("authors-empty")

        app.buttons["Добавить книгу"].tap()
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
        XCTAssertTrue(element(app, beginning: "Фрэнк Герберт. Обычная карточка, 1 книга.").waitForExistence(timeout: 6))
        XCTAssertFalse(app.staticTexts["Коллекция ждёт первую карточку"].exists)
    }

    @MainActor
    func testALoadErrorWithARetry() {
        let app = launch(["-fail", "listAuthors", "-failWith", "network", "-failTimes", "1"])
        app.buttons["Авторы"].tap()
        XCTAssertTrue(app.staticTexts["Не удалось открыть коллекцию"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Коллекция авторов"].exists)
        XCTAssertTrue(app.staticTexts["Нет связи. Проверь интернет."].exists)
        XCTAssertTrue(app.staticTexts["Книги никуда не делись — они хранятся на сервере."].exists)
        saveScreenshot("authors-error")
        app.buttons["Повторить"].tap()
        XCTAssertTrue(element(app, beginning: "Аркадий и Борис Стругацкие").waitForExistence(timeout: 5))
    }
}
