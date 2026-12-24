@testable import ReadingQuest
import XCTest

final class RewardContentTests: XCTestCase {
    func testALevelUpWithAnAchievementAsOnTheBoard() {
        let content = RewardContent(Reward(
            xp: 296, levelUp: LevelUp(level: 6, title: "Мудрец"), newAuthor: false, unlocked: ["Книжный червь"]
        ))
        XCTAssertEqual(content.xp, "+296")
        XCTAssertEqual(content.lines, ["Уровень 6 — Мудрец!", "Достижение: Книжный червь"])
        XCTAssertEqual(content.accessibilityLabel, "Плюс 296 XP. Уровень 6 — Мудрец! Достижение: Книжный червь")
        XCTAssertEqual(content.confetti, .dense)
    }

    func testTheFirstBookWithANewAuthor() {
        let content = RewardContent(Reward(
            xp: 256, levelUp: nil, newAuthor: true, unlocked: ["Первая страница", "Тяжеловес"]
        ))
        XCTAssertEqual(content.lines, [
            "Достижение: Первая страница", "Достижение: Тяжеловес", "Новый автор в коллекции",
        ])
        XCTAssertEqual(
            content.accessibilityLabel,
            "Плюс 256 XP. Достижение: Первая страница. Достижение: Тяжеловес. Новый автор в коллекции"
        )
        XCTAssertEqual(content.confetti, .normal)
    }

    func testABookWithNothingElseStillSaysItIsOnTheShelf() {
        let content = RewardContent(Reward(xp: 60, levelUp: nil, newAuthor: false, unlocked: []))
        XCTAssertEqual(content.lines, ["Книга на полке"])
        XCTAssertEqual(content.accessibilityLabel, "Плюс 60 XP. Книга на полке")
    }

    func testConfettiIsDenserOnANewLevel() {
        XCTAssertGreaterThan(RewardContent.Confetti.dense.pieces, RewardContent.Confetti.normal.pieces)
        XCTAssertEqual(RewardContent.duration, 4, accuracy: 0.01)
    }

    func testCountUpFromTheOldValue() {
        let old = Format.number(1758)
        let new = Format.number(2054)
        XCTAssertEqual(CountUp.text(new, from: old, progress: 0), old)
        XCTAssertEqual(CountUp.text(new, from: old, progress: 0.5), Format.number(1906))
        XCTAssertEqual(CountUp.text(new, from: old, progress: 1), new)
        XCTAssertEqual(CountUp.text("3,8k", from: "3,1k", progress: 0.5), "3,5k")
        XCTAssertEqual(CountUp.text("10", from: "9", progress: 0.4), "9")
        XCTAssertEqual(CountUp.text("1k", from: "980", progress: 0), "0k", "units differ: counts from 0")
    }
}
