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
        let app = launch(["-firstLaunch", "welcome"])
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
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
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
        let app = launch(["-firstLaunch", "welcome"])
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

    @MainActor
    func testSeeTheExampleLoadsItsBooks() {
        let app = launch(["-firstLaunch", "welcome", "-latency", "5000"])
        let button = app.buttons["Посмотреть на примере"]
        XCTAssertTrue(button.waitForExistence(timeout: 15))
        button.tap()
        XCTAssertTrue(element(app, label: "Загружаем пример полки").waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Главная"].exists, "the tab bar is there while loading")
        saveScreenshot("example-loading")
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 15))
        XCTAssertTrue(element(app, label: "Уровень 5, Архивариус. 1\u{00A0}758 опыта. До уровня 6 осталось 242").exists)

        app.terminate()
        let again = launch([])
        XCTAssertTrue(again.buttons["Главная"].waitForExistence(timeout: 8), "no welcome after the example")
    }

    @MainActor
    func testExampleFromTheEmptyHome() {
        let app = launch(["-firstLaunch", "0", "-latency", "5000"])
        let button = app.buttons["Пример"]
        XCTAssertTrue(button.waitForExistence(timeout: 15))
        button.tap()
        XCTAssertTrue(element(app, label: "Загружаем пример полки").waitForExistence(timeout: 3))
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 15))
    }

    @MainActor
    func testFailedExampleShowsAnAlertAndCancelKeepsTheEmptyHome() {
        let app = launch(["-firstLaunch", "welcome", "-fail", "loadExample", "-failWith", "network"])
        let button = app.buttons["Посмотреть на примере"]
        XCTAssertTrue(button.waitForExistence(timeout: 15))
        button.tap()
        let alert = app.alerts["Не удалось загрузить пример"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["Нет соединения с сервером"].exists)
        saveScreenshot("example-error")
        alert.buttons["Отмена"].tap()
        XCTAssertTrue(app.staticTexts["Начни свой квест"].waitForExistence(timeout: 3))

        app.terminate()
        let again = launch([])
        XCTAssertTrue(again.buttons["Главная"].waitForExistence(timeout: 5), "the welcome counts as done")
    }

    @MainActor
    func testRetryAfterAFailedExample() {
        let app = launch(["-firstLaunch", "0", "-fail", "loadExample", "-failTimes", "1"])
        let button = app.buttons["Пример"]
        XCTAssertTrue(button.waitForExistence(timeout: 15))
        button.tap()
        let alert = app.alerts["Не удалось загрузить пример"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Повторить"].tap()
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 15))
    }

    @MainActor
    func testSplashOnlyOnTheVeryFirstLaunch() {
        let app = launch(["-firstLaunch", "1"])
        let splash = element(app, label: "Загрузка")
        XCTAssertTrue(splash.waitForExistence(timeout: 3))
        saveScreenshot("splash")
        XCTAssertTrue(app.buttons["Добавить первую книгу"].waitForExistence(timeout: 6))
        let gone = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: splash)
        wait(for: [gone], timeout: 3)

        app.terminate()
        let again = launch([])
        XCTAssertTrue(again.buttons["Добавить первую книгу"].waitForExistence(timeout: 5))
        XCTAssertFalse(element(again, label: "Загрузка").exists, "the splash was already shown")
    }
}
