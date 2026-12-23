@testable import ReadingQuest
import XCTest

/// Empty states of the home screen: a newcomer, a lost streak, every weekly quest done.
final class HomeEmptyContentTests: XCTestCase {
    func testNewcomerStartsTheQuest() throws {
        let content = try HomeContent(summary: fixtureSummary("empty"), today: testNow)
        XCTAssertEqual(content.level.caption, "Уровень 1")
        XCTAssertEqual(content.level.totalXP, "0")
        XCTAssertEqual(content.start, HomeContent.Notice(
            title: "Начни свой квест",
            message: "Добавь прочитанную книгу — получишь опыт, карточку автора и первое достижение. "
                + "Чем больше книг и авторов, тем выше уровень.",
            action: "Добавить книгу",
            secondaryAction: "Пример",
            hint: "Первая книга сразу даёт медаль «Первая страница» и карточку автора."
        ))
        XCTAssertNil(content.streakLost, "a newcomer sees the start, not a lost streak")
        XCTAssertFalse(content.quests.isEmpty)
        XCTAssertTrue(content.recentBooks.isEmpty)
    }

    func testReadersWithBooksDoNotSeeTheStart() throws {
        XCTAssertNil(try HomeContent(summary: fixtureSummary("demo"), today: testNow).start)
        XCTAssertNil(try HomeContent(summary: fixtureSummary("newbie"), today: testNow).start)
    }

    func testLostStreak() throws {
        let content = try HomeContent(summary: fixtureSummary("streak-lost"), today: testNow)
        XCTAssertNil(content.start)
        XCTAssertEqual(content.streakLost, HomeContent.Notice(
            title: "Серия погасла",
            message: "На этой неделе ещё нет книг. Одна книга до воскресенья — и огонь загорится снова.",
            action: "Зажечь снова",
            hint: nil
        ))
        XCTAssertNil(try HomeContent(summary: fixtureSummary("demo"), today: testNow).streakLost)
    }

    func testAllQuestsDone() throws {
        let content = try HomeContent(summary: fixtureSummary("quests-done"), today: testNow)
        XCTAssertEqual(content.questsDone, HomeContent.Notice(
            title: "Все квесты недели выполнены",
            message: "Новые появятся через 5 дней, в понедельник. А опыт за книги идёт как обычно.",
            action: nil,
            hint: nil
        ))
        XCTAssertEqual(content.quests.map(\.status), ["готово", "готово", "готово"])
        XCTAssertNil(try HomeContent(summary: fixtureSummary("demo"), today: testNow).questsDone)
    }

    func testWhenTheNextQuestsCome() throws {
        let summary = try fixtureSummary("quests-done") // questsResetAt 2026-12-21
        func message(_ day: Int) -> String? {
            HomeContent(summary: summary, today: localDate(2026, 12, day)).questsDone?.message
        }
        XCTAssertEqual(message(17), "Новые появятся через 4 дня, в понедельник. А опыт за книги идёт как обычно.")
        XCTAssertEqual(message(20), "Новые появятся завтра, в понедельник. А опыт за книги идёт как обычно.")
        XCTAssertEqual(message(21), "Новые появятся сегодня, в понедельник. А опыт за книги идёт как обычно.")
        XCTAssertEqual(message(22), "Новые появятся сегодня, в понедельник. А опыт за книги идёт как обычно.")
    }
}
