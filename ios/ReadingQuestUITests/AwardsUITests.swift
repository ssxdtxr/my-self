import XCTest

final class AwardsUITests: XCTestCase {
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
    func element(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    @MainActor
    func testTheDemoAwardsAsOnTheBoard() {
        let app = launch()
        app.buttons["Награды"].tap()
        XCTAssertTrue(app.staticTexts["Достижения"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Открыто 6 из 9"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "Первая страница. Добавь первую книгу. Получено").exists)
        XCTAssertTrue(element(app, "Книжный червь. Прочитай 10 книг. Пока нет: 9 из 10").exists)
        sleep(1)
        saveScreenshot("awards")
    }

    @MainActor
    func testSkeletonsWhileTheAwardsLoad() {
        let app = launch(["-latency", "3000"])
        app.buttons["Награды"].tap()
        let loading = element(app, "Загружаем достижения")
        XCTAssertTrue(loading.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Достижения"].exists)
        saveScreenshot("awards-loading")
        XCTAssertTrue(app.staticTexts["Открыто 6 из 9"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testTheTenthBookOpensTheBookworm() {
        let app = launch()
        app.buttons["Награды"].tap()
        XCTAssertTrue(app.staticTexts["Открыто 6 из 9"].waitForExistence(timeout: 5))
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
        XCTAssertTrue(app.staticTexts["Открыто 7 из 9"].waitForExistence(timeout: 6))
        XCTAssertTrue(element(app, "Книжный червь. Прочитай 10 книг. Получено").exists)
    }

    @MainActor
    func testLargeTextAndScrollToTop() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        app.buttons["Награды"].tap()
        let header = app.staticTexts["Достижения"]
        XCTAssertTrue(header.waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "Первая страница. Добавь первую книгу. Получено").waitForExistence(timeout: 5))
        saveScreenshot("awards-large-text")
        app.swipeUp()
        app.swipeUp()
        XCTAssertFalse(header.isHittable)
        app.buttons["Награды"].tap()
        let deadline = Date().addingTimeInterval(3)
        while !header.isHittable, Date() < deadline {
            usleep(100_000)
        }
        XCTAssertTrue(header.isHittable)
    }

    @MainActor
    func testNoMedalsAsOnTheBoard() {
        let app = launch(scenario: "empty")
        app.buttons["Награды"].tap()
        XCTAssertTrue(app.staticTexts["Первая медаль — за первую книгу"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Пока ни одной — но первая совсем рядом"].exists)
        XCTAssertTrue(element(app, "Ближе всего. Первая страница. Добавь первую книгу. Пока нет: 0 из 1").exists)
        XCTAssertTrue(element(app, "Книжный червь. Прочитай 10 книг. Пока нет: 0 из 10").exists)
        saveScreenshot("awards-empty")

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
        XCTAssertTrue(app.staticTexts["Открыто 2 из 9"].waitForExistence(timeout: 6), "first page and heavyweight")
        XCTAssertTrue(element(app, "Первая страница. Добавь первую книгу. Получено").exists)
        XCTAssertFalse(app.staticTexts["Первая медаль — за первую книгу"].exists)
    }

    @MainActor
    func testALoadErrorWithARetry() {
        let app = launch(["-fail", "listAchievements", "-failWith", "network", "-failTimes", "1"])
        app.buttons["Награды"].tap()
        XCTAssertTrue(app.staticTexts["Не удалось открыть достижения"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Достижения"].exists)
        XCTAssertTrue(app.staticTexts["Нет связи. Проверь интернет."].exists)
        XCTAssertTrue(app.staticTexts["Книги никуда не делись — они хранятся на сервере."].exists)
        saveScreenshot("awards-error")
        app.buttons["Повторить"].tap()
        XCTAssertTrue(app.staticTexts["Открыто 6 из 9"].waitForExistence(timeout: 5))
    }
}
