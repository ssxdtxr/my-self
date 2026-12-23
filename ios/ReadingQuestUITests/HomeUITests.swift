import XCTest

final class HomeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-scenario", "demo", "-now", "2026-12-16", "-latency", "0", "-persist", "0"] + extra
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
}
