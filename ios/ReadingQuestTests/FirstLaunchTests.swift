@testable import ReadingQuest
import XCTest

/// Which screen the app opens with: the welcome on the first launch, then straight to the app.
final class FirstLaunchTests: XCTestCase {
    private var suite = ""

    override func setUp() {
        suite = "FirstLaunchTests-\(UUID().uuidString)"
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suite)
    }

    func testAFreshInstallOpensTheWelcome() {
        XCTAssertEqual(FirstLaunchStore(suiteName: suite).initialScreen, .welcome)
    }

    func testAfterTheWelcomeTheAppOpensStraightAway() {
        FirstLaunchStore(suiteName: suite).welcomeDone = true
        XCTAssertEqual(FirstLaunchStore(suiteName: suite).initialScreen, .app, "remembered between launches")
    }

    func testFirstLaunchArgumentForcesOrSkipsTheWelcome() {
        let store = FirstLaunchStore(suiteName: suite)
        store.welcomeDone = true
        store.splashShown = true
        store.apply(argument: "1")
        XCTAssertEqual(store.initialScreen, .welcome)
        XCTAssertFalse(store.splashShown)
        store.apply(argument: "0")
        XCTAssertEqual(store.initialScreen, .app)
        XCTAssertTrue(store.splashShown)
        store.apply(argument: "yes")
        XCTAssertEqual(store.initialScreen, .app, "unknown values change nothing")
    }

    func testLaunchReadsTheFirstLaunchArgument() {
        let first = AppDependencies.launch(
            arguments: ["-persist", "0", "-latency", "0", "-firstLaunch", "1"],
            firstLaunchSuite: suite
        )
        XCTAssertEqual(first.firstLaunch.initialScreen, .welcome)
        let again = AppDependencies.launch(
            arguments: ["-persist", "0", "-latency", "0", "-firstLaunch", "0"],
            firstLaunchSuite: suite
        )
        XCTAssertEqual(again.firstLaunch.initialScreen, .app)
    }

    func testWelcomeTexts() {
        XCTAssertEqual(WelcomeContent.title, "Книжный квест")
        XCTAssertEqual(WelcomeContent.subtitle, "Записывай прочитанные книги и прокачивай себя как читателя.")
        XCTAssertEqual(WelcomeContent.steps.map(\.title), ["Добавляй прочитанное", "Собирай авторов", "Держи серию"])
        XCTAssertEqual(WelcomeContent.steps.map(\.icon), [.quest, .newAuthor, .flame])
        XCTAssertEqual(
            WelcomeContent.steps.map(\.accessibilityLabel),
            [
                "Добавляй прочитанное. За каждую книгу — опыт и новый уровень.",
                "Собирай авторов. Каждая книга автора повышает редкость его карточки.",
                "Держи серию. Книга каждую неделю, квесты и достижения.",
            ]
        )
        XCTAssertEqual(WelcomeContent.addFirstBook, "Добавить первую книгу")
        XCTAssertEqual(WelcomeContent.seeExample, "Посмотреть на примере")
    }
}
