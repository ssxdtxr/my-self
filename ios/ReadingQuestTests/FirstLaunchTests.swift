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

    func testAFreshInstallOpensTheSplashThenTheWelcome() {
        let store = FirstLaunchStore(suiteName: suite)
        XCTAssertEqual(store.initialScreen, .splash)
        store.splashShown = true
        XCTAssertEqual(FirstLaunchStore(suiteName: suite).initialScreen, .welcome, "no splash the second time")
    }

    func testSplashContent() {
        XCTAssertEqual(SplashContent.title, "Книжный квест")
        XCTAssertEqual(SplashContent.phrases, ["Сдуваем пыль с полок…", "Пересчитываем страницы…", "Полируем медали…"])
        XCTAssertEqual(SplashContent.phrase(at: 0, reduceMotion: false), "Сдуваем пыль с полок…")
        XCTAssertEqual(SplashContent.phrase(at: 1.0, reduceMotion: false), "Пересчитываем страницы…")
        XCTAssertEqual(SplashContent.phrase(at: 1.9, reduceMotion: false), "Полируем медали…")
        XCTAssertEqual(SplashContent.phrase(at: 1.9, reduceMotion: true), "Сдуваем пыль с полок…", "one phrase")
        XCTAssertEqual(SplashContent.duration, 2.2, accuracy: 0.01)
        XCTAssertEqual(SplashContent.accessibilityLabel, "Загрузка")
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
        XCTAssertEqual(store.initialScreen, .splash)
        XCTAssertFalse(store.splashShown)
        store.apply(argument: "0")
        XCTAssertEqual(store.initialScreen, .app)
        XCTAssertTrue(store.splashShown)
        store.apply(argument: "welcome")
        XCTAssertEqual(store.initialScreen, .welcome, "the welcome without the splash")
        store.apply(argument: "yes")
        XCTAssertEqual(store.initialScreen, .welcome, "unknown values change nothing")
    }

    func testLaunchReadsTheFirstLaunchArgument() {
        let first = AppDependencies.launch(
            arguments: ["-persist", "0", "-latency", "0", "-firstLaunch", "1"],
            firstLaunchSuite: suite
        )
        XCTAssertEqual(first.firstLaunch.initialScreen, .splash)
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
