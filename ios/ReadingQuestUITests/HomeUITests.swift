import XCTest

final class HomeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ extra: [String] = [], scenario: String = "demo") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [
            "-scenario",
            scenario,
            "-now",
            "2026-12-16",
            "-latency",
            "0",
            "-persist",
            "0",
            "-firstLaunch",
            "0",
        ] + extra
        app.launch()
        return app
    }

    @MainActor
    private func element(_ app: XCUIApplication, label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    @MainActor
    func testDemoHomeShowsEverySection() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["Среда, 16 декабря"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Книжный квест"].exists)
        XCTAssertTrue(element(app, label: "Уровень 5, Архивариус. 1\u{00A0}758 опыта. До уровня 6 осталось 242").exists)
        for label in ["9 книг", "6 авторов", "3\u{00A0}104 страницы", "9 недель подряд. Эта неделя засчитана"] {
            XCTAssertTrue(element(app, label: label).exists, "нет «\(label)»")
        }
        XCTAssertTrue(element(app, label: "Неделя с 30 ноября: есть книга").exists)
        XCTAssertTrue(element(app, label: "Эта неделя: есть книга").exists)
        saveScreenshot("home-demo")

        let quests = app.staticTexts["Квесты недели"]
        XCTAssertTrue(quests.exists)
        XCTAssertTrue(element(app, label: "Прочитай 2 книги за неделю: 1 из 2, награда 120 опыта").exists)
        XCTAssertTrue(element(app, label: "Открой нового автора: готово, награда 80 опыта").exists)

        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Последние трофеи"].waitForExistence(timeout: 2))
        XCTAssertTrue(element(app, label: "Мастер и Маргарита, Михаил Булгаков, +270 опыта").exists)
        XCTAssertTrue(element(app, label: "Преступление и наказание, Фёдор Достоевский, +254 опыта").exists)
        saveScreenshot("home-demo-bottom")
    }

    @MainActor
    func testTappingHomeAgainScrollsToTop() {
        let app = launch()
        let date = app.staticTexts["Среда, 16 декабря"]
        XCTAssertTrue(date.waitForExistence(timeout: 5))
        app.swipeUp()
        app.swipeUp()
        XCTAssertFalse(date.isHittable)

        app.buttons["Главная"].tap()
        let visible = NSPredicate(format: "hittable == true")
        expectation(for: visible, evaluatedWith: date)
        waitForExpectations(timeout: 3)
    }

    @MainActor
    func testLargestTextStillShowsEverything() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
        XCTAssertTrue(app.staticTexts["Книжный квест"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, label: "9 книг").exists)
        saveScreenshot("home-demo-accessibility-xl")
        app.swipeUp()
        saveScreenshot("home-demo-accessibility-xl-2")
    }

    @MainActor
    func testNewcomerSeesTheStartAndCanAddABook() {
        let app = launch(scenario: "empty")
        XCTAssertTrue(app.staticTexts["Начни свой квест"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, label: "Уровень 1, Новичок. 0 опыта. До уровня 2 осталось 400").exists)
        XCTAssertTrue(app.staticTexts["Первая книга сразу даёт медаль «Первая страница» и карточку автора."].exists)
        XCTAssertFalse(element(app, label: "0 книг").exists, "no counters for a newcomer")
        XCTAssertFalse(app.staticTexts["Последние трофеи"].exists)
        saveScreenshot("home-empty")
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Квесты недели"].exists)
        saveScreenshot("home-empty-bottom")

        app.swipeDown()
        app.buttons["Добавить книгу"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testLostStreakOffersToLightItAgain() {
        let app = launch(scenario: "streak-lost")
        XCTAssertTrue(app.staticTexts["Серия погасла"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[
            "На этой неделе ещё нет книг. Одна книга до воскресенья — и огонь загорится снова."
        ].exists)
        XCTAssertFalse(element(app, label: "Эта неделя: нет книг").exists, "the week chain is replaced")
        saveScreenshot("home-streak-lost")

        app.buttons["Зажечь снова"].tap()
        XCTAssertTrue(app.staticTexts["Новый трофей"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testAllQuestsDoneSaysWhenNewOnesCome() {
        let app = launch(scenario: "quests-done")
        XCTAssertTrue(app.staticTexts["Книжный квест"].waitForExistence(timeout: 5))
        app.swipeUp()
        let title = app.staticTexts["Все квесты недели выполнены"]
        XCTAssertTrue(title.waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts[
            "Новые появятся через 5 дней, в понедельник. А опыт за книги идёт как обычно."
        ].exists)
        XCTAssertTrue(element(app, label: "Открой нового автора: готово, награда 80 опыта").exists)
        saveScreenshot("home-quests-done")
    }

    @MainActor
    func testEmptyStatesAtTheLargestText() {
        let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        for scenario in ["empty", "streak-lost"] {
            let app = launch(largest, scenario: scenario)
            XCTAssertTrue(app.staticTexts["Книжный квест"].waitForExistence(timeout: 5))
            app.swipeUp()
            saveScreenshot("home-\(scenario)-accessibility-xl")
            app.terminate()
        }
    }

    @MainActor
    func testSkeletonsWhileTheSummaryLoads() {
        let app = launch(["-latency", "3000"])
        let loading = element(app, label: "Загружаем прогресс")
        XCTAssertTrue(loading.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Среда, 16 декабря"].exists, "the header is there from the start")
        XCTAssertTrue(app.staticTexts["Книжный квест"].exists)
        saveScreenshot("home-loading")

        app.buttons["Полка"].tap()
        XCTAssertTrue(app.staticTexts["Скоро здесь появится"].waitForExistence(timeout: 2), "the tab bar works")
        app.buttons["Главная"].tap()
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 8))
        XCTAssertFalse(loading.exists)
    }

    @MainActor
    func testNetworkErrorScreen() {
        let app = launch(["-fail", "getSummary", "-failWith", "network"])
        XCTAssertTrue(app.staticTexts["Не удалось загрузить прогресс"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Нет связи. Проверь интернет."].exists)
        XCTAssertTrue(app.staticTexts["Книги и опыт никуда не делись — они хранятся на сервере."].exists)
        XCTAssertTrue(app.buttons["Полка"].exists, "the tab bar works on the error")
        saveScreenshot("home-error-network")
    }

    @MainActor
    func testUnavailableErrorRetriesIntoTheHome() {
        let app = launch(["-fail", "getSummary", "-failTimes", "1", "-latency", "1500"])
        XCTAssertTrue(app.staticTexts["Сервер не ответил. Попробуй ещё раз."].waitForExistence(timeout: 6))
        app.buttons["Повторить"].tap()
        let busy = app.buttons["Загружаем…"]
        XCTAssertTrue(busy.waitForExistence(timeout: 2))
        XCTAssertFalse(busy.isEnabled)
        XCTAssertTrue(app.staticTexts["Не удалось загрузить прогресс"].exists, "the error stays until the answer")
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 6))
    }

    @MainActor
    func testFailedRefreshKeepsTheDataWithABanner() {
        let app = launch(["-fail", "getSummary", "-failAfter", "1", "-latency", "300"])
        XCTAssertTrue(element(app, label: "9 книг").waitForExistence(timeout: 5))
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        top.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)))
        let banner = app.staticTexts["Не удалось обновить прогресс. Показаны последние данные."]
        XCTAssertTrue(banner.waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, label: "9 книг").exists, "the last data stays")
        XCTAssertTrue(app.buttons["Повторить"].exists)
        saveScreenshot("home-refresh-failed")
    }
}
