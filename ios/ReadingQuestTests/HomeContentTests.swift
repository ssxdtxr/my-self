@testable import ReadingQuest
import XCTest

/// What the home screen shows for a summary: texts and VoiceOver phrases, no game rules.
final class HomeContentTests: XCTestCase {
    private func demo() throws -> HomeContent {
        try HomeContent(summary: fixtureSummary("demo"), today: testNow)
    }

    func testHeaderAndLevel() throws {
        let content = try demo()
        XCTAssertEqual(content.today, "Среда, 16 декабря")
        XCTAssertEqual(content.level.caption, "Уровень 5")
        XCTAssertEqual(content.level.title, "Архивариус")
        XCTAssertEqual(content.level.totalXP, "1\u{00A0}758")
        XCTAssertEqual(content.level.progress, "158 / 400 XP")
        XCTAssertEqual(content.level.remaining, "ещё 242 до уровня 6")
        XCTAssertEqual(content.level.nextLevel, 6)
        XCTAssertEqual(content.level.fraction, 158.0 / 400, accuracy: 0.0001)
        XCTAssertEqual(
            content.level.accessibilityLabel,
            "Уровень 5, Архивариус. 1\u{00A0}758 опыта. До уровня 6 осталось 242"
        )
    }

    func testStatsWithPluralsAndCompactPages() throws {
        let stats = try demo().stats
        XCTAssertEqual(stats.map(\.value), ["9", "6", "3,1k"])
        XCTAssertEqual(stats.map(\.label), ["книг", "авторов", "страниц"])
        XCTAssertEqual(stats.map(\.accessibilityLabel), ["9 книг", "6 авторов", "3\u{00A0}104 страницы"])
    }

    func testFewPagesAgreeWithTheNumber() throws {
        var summary = try fixtureSummary("newbie")
        summary.pages = 96
        let pages = try XCTUnwrap(HomeContent(summary: summary, today: testNow).stats.last)
        XCTAssertEqual(pages.value, "96")
        XCTAssertEqual(pages.label, "страниц")
        summary.pages = 2
        XCTAssertEqual(HomeContent(summary: summary, today: testNow).stats.last?.label, "страницы")
        summary.pages = 1
        XCTAssertEqual(HomeContent(summary: summary, today: testNow).stats.map(\.label), ["книга", "автор", "страница"])
    }

    func testStreakThisWeekCounted() throws {
        let streak = try demo().streak
        XCTAssertEqual(streak.count, "9")
        XCTAssertEqual(streak.unit, "недель подряд")
        XCTAssertTrue(streak.thisWeekCounted)
        XCTAssertEqual(streak.status, "Эта неделя засчитана")
        XCTAssertEqual(streak.accessibilityLabel, "9 недель подряд. Эта неделя засчитана")
        XCTAssertEqual(
            streak.weeks.map(\.caption),
            ["26.10", "2.11", "9.11", "16.11", "23.11", "30.11", "7.12", "сейчас"]
        )
        XCTAssertEqual(streak.weeks.first?.accessibilityLabel, "Неделя с 26 октября: есть книга")
        XCTAssertEqual(streak.weeks.last?.accessibilityLabel, "Эта неделя: есть книга")
        XCTAssertEqual(streak.weeks.map(\.isCurrent), [false, false, false, false, false, false, false, true])
    }

    func testStreakWaitingForThisWeek() throws {
        var summary = try fixtureSummary("demo")
        summary.recentWeeks[summary.recentWeeks.count - 1].active = false
        let streak = HomeContent(summary: summary, today: testNow).streak
        XCTAssertFalse(streak.thisWeekCounted)
        XCTAssertEqual(streak.status, "Прочитай книгу до воскресенья")
        XCTAssertEqual(streak.weeks.last?.accessibilityLabel, "Эта неделя: нет книг")
    }

    func testQuests() throws {
        let quests = try demo().quests
        XCTAssertEqual(
            quests.map(\.title),
            ["Прочитай 2 книги за неделю", "Открой нового автора", "Поставь книге 5 звёзд"]
        )
        XCTAssertEqual(quests.map(\.icon), [.pages, .check, .check])
        XCTAssertEqual(quests.map(\.reward), ["+120", "+80", "+30"])
        XCTAssertEqual(quests.map(\.status), ["1 / 2", "готово", "готово"])
        XCTAssertEqual(quests.map(\.fraction), [0.5, 1, 1])
        XCTAssertEqual(quests.first?.accessibilityLabel, "Прочитай 2 книги за неделю: 1 из 2, награда 120 опыта")
        XCTAssertEqual(quests.last?.accessibilityLabel, "Поставь книге 5 звёзд: готово, награда 30 опыта")
    }

    func testQuestIconsBeforeDone() throws {
        var summary = try fixtureSummary("demo")
        summary.quests = summary.quests.map { var quest = $0; quest.done = false; quest.current = 0; return quest }
        let quests = HomeContent(summary: summary, today: testNow).quests
        XCTAssertEqual(quests.map(\.icon), [.pages, .newAuthor, .starFilled])
        XCTAssertEqual(quests.map(\.status), ["0 / 2", "0 / 1", "0 / 1"])
    }

    func testRecentBooks() throws {
        let books = try demo().recentBooks
        XCTAssertEqual(books.map(\.title), ["Мастер и Маргарита", "Сто лет одиночества", "Преступление и наказание"])
        XCTAssertEqual(books.map(\.initial), ["М", "С", "П"])
        XCTAssertEqual(books.map(\.xp), ["+270", "+262", "+254"])
        XCTAssertEqual(books.first?.accessibilityLabel, "Мастер и Маргарита, Михаил Булгаков, +270 опыта")
    }
}
