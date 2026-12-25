@testable import ReadingQuest
import XCTest

final class AwardsContentTests: XCTestCase {
    private func achievement(_ id: AchievementID, _ current: Int, _ goal: Int) -> Achievement {
        Achievement(
            id: id,
            name: "Имя",
            description: "Описание",
            current: current,
            goal: goal,
            unlocked: current >= goal
        )
    }

    func testTheHeaderCountsUnlocked() {
        let content = AwardsContent(achievements: [
            achievement(.first, 1, 1), achievement(.worm, 9, 10), achievement(.collector, 5, 5),
        ])
        XCTAssertEqual(content.opened, "Открыто 2 из 3")
    }

    func testAnOpenMedal() throws {
        let medal = try XCTUnwrap(AwardsContent(achievements: [
            Achievement(
                id: .first, name: "Первая страница", description: "Добавь первую книгу", current: 3, goal: 1,
                unlocked: true
            ),
        ]).medals.first)
        XCTAssertTrue(medal.unlocked)
        XCTAssertEqual(medal.icon, .medalFirstPage)
        XCTAssertEqual(medal.progress, "Получено")
        XCTAssertEqual(medal.accessibilityLabel, "Первая страница. Добавь первую книгу. Получено")
    }

    func testALockedMedalShowsHowFar() throws {
        let medal = try XCTUnwrap(AwardsContent(achievements: [
            Achievement(
                id: .worm, name: "Книжный червь", description: "Прочитай 10 книг", current: 9, goal: 10, unlocked: false
            ),
        ]).medals.first)
        XCTAssertFalse(medal.unlocked)
        XCTAssertEqual(medal.icon, .medalBookworm)
        XCTAssertEqual(medal.progress, "9 / 10")
        XCTAssertEqual(medal.accessibilityLabel, "Книжный червь. Прочитай 10 книг. Пока нет: 9 из 10")
    }

    func testBigNumbersAreGroupedAndCapped() throws {
        let medals = AwardsContent(achievements: [
            achievement(.marathon, 1200, 3000),
            Achievement(id: .omnivore, name: "В", description: "О", current: 5, goal: 4, unlocked: false),
        ]).medals
        XCTAssertEqual(medals[0].progress, "1\u{00A0}200 / 3\u{00A0}000")
        XCTAssertEqual(medals[1].progress, "4 / 4", "never past the goal")
    }

    func testEveryIDHasItsMedal() {
        let ids: [AchievementID] = [.first, .worm, .collector, .loyal, .marathon, .omnivore, .heavy, .streak, .legend]
        let icons = ids.map { AwardsContent.icon($0) }
        XCTAssertEqual(icons, [
            .medalFirstPage, .medalBookworm, .medalCollector, .medalLoyal, .medalMarathon, .medalOmnivore,
            .medalHeavyweight, .medalStreak, .medalLegend,
        ])
    }
}

final class AwardsModelTests: XCTestCase {
    @MainActor
    func testLoadsTheDemoAwardsAsOnTheBoard() async throws {
        let model = AwardsModel(api: testServer())
        XCTAssertEqual(model.state, .loading)
        await model.load()
        let content = try XCTUnwrap(model.content)
        XCTAssertEqual(content.opened, "Открыто 6 из 9")
        XCTAssertEqual(content.medals.map(\.progress)[0 ... 1], ["Получено", "9 / 10"])
    }

    @MainActor
    func testFailureRefreshAndRetry() async {
        let failing = AwardsModel(api: testServer(fail: [.listAchievements], failWith: .network))
        await failing.load()
        XCTAssertEqual(failing.state, .failed(APIError(code: .network, message: "Нет соединения с сервером")))

        var config = MockConfig(
            scenario: .demo, latency: 0, fail: [.listAchievements], failWith: .network, persist: false
        )
        config.failAfter = 1
        let model = AwardsModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil))
        await model.load()
        let before = model.content
        XCTAssertNotNil(before)
        await model.refresh()
        XCTAssertEqual(model.content, before)

        var once = MockConfig(
            scenario: .demo,
            latency: 0,
            fail: [.listAchievements],
            failWith: .network,
            persist: false
        )
        once.failTimes = 1
        let retrying = AwardsModel(api: MockQuestServer(config: once, now: { testNow }, storage: nil))
        await retrying.load()
        await retrying.retry()
        XCTAssertEqual(retrying.content?.medals.count, 9)
        XCTAssertFalse(retrying.isRetrying)
    }
}

final class MedalMotionTests: XCTestCase {
    func testTimings() {
        XCTAssertEqual(MedalMotion.period, 3.4)
        XCTAssertEqual(MedalMotion.offset(index: 0), 1, accuracy: 0.001)
        XCTAssertEqual(MedalMotion.offset(index: 2), 1.5, accuracy: 0.001)
        XCTAssertEqual(MedalMotion.badgeDelay(index: 0), 0.3, accuracy: 0.001)
        XCTAssertEqual(MedalMotion.badgeDelay(index: 2), 0.4, accuracy: 0.001)
    }

    func testTheGlintAndSwingComeAtTheEndOfEachPeriod() {
        XCTAssertNil(MedalMotion.phase(time: 0.5, index: 0), "still before its start")
        XCTAssertNil(MedalMotion.phase(time: 1.2, index: 0), "still for the first three quarters")
        let phase = MedalMotion.phase(time: 1 + 3.4 * 0.875, index: 0)
        XCTAssertEqual(phase ?? -1, 0.5, accuracy: 0.001, "halfway through the active quarter")
        XCTAssertNotNil(MedalMotion.phase(time: 1 + 3.4 + 3.4 * 0.8, index: 0), "it repeats")
    }

    func testTheSwingAsOnTheBoard() {
        XCTAssertEqual(MedalMotion.swing(phase: 0), 0, accuracy: 0.01)
        XCTAssertEqual(MedalMotion.swing(phase: 0.44), 14, accuracy: 0.5) // 86 % of the period
        XCTAssertEqual(MedalMotion.swing(phase: 0.68), -9, accuracy: 0.5) // 92 %
        XCTAssertEqual(MedalMotion.swing(phase: 1), 0, accuracy: 0.01)
    }
}

final class AwardsEmptyTests: XCTestCase {
    private func achievement(_ id: AchievementID, _ current: Int, _ goal: Int) -> Achievement {
        Achievement(
            id: id,
            name: "Имя",
            description: "Описание",
            current: current,
            goal: goal,
            unlocked: current >= goal
        )
    }

    func testTheEmptyStateTexts() {
        XCTAssertEqual(AwardsContent.emptySubtitle, "Пока ни одной — но первая совсем рядом")
        let notice = AwardsContent.emptyNotice
        XCTAssertEqual(notice.title, "Первая медаль — за первую книгу")
        XCTAssertEqual(
            notice.message,
            "Добавь любую прочитанную книгу, и «Первая страница» откроется сразу. "
                + "Остальные медали ниже, у каждой видно, сколько осталось."
        )
        XCTAssertEqual(notice.action, "Добавить книгу")
        XCTAssertNil(notice.secondaryAction)
    }

    func testTheClosestMedal() {
        let none = AwardsContent(achievements: [
            achievement(.first, 0, 1), achievement(.worm, 0, 10), achievement(.collector, 0, 5),
        ])
        XCTAssertTrue(none.noneOpened)
        XCTAssertEqual(none.closest, .first, "a tie: the first in order")
        let some = AwardsContent(achievements: [
            achievement(.worm, 3, 10), achievement(.loyal, 2, 3), achievement(.omnivore, 1, 4),
        ])
        XCTAssertEqual(some.closest, .loyal)
    }

    func testTheClosestMedalSaysSo() throws {
        let content = AwardsContent(achievements: [
            Achievement(
                id: .first,
                name: "Первая страница",
                description: "Добавь первую книгу",
                current: 0,
                goal: 1,
                unlocked: false
            ),
        ])
        let medal = try XCTUnwrap(content.medals.first)
        XCTAssertEqual(
            content.accessibilityLabel(for: medal),
            "Ближе всего. Первая страница. Добавь первую книгу. Пока нет: 0 из 1"
        )
    }

    func testTheLoadErrorTexts() {
        let network = AwardsContent.loadError(APIError(code: .network, message: ""))
        XCTAssertEqual(network.title, "Не удалось открыть достижения")
        XCTAssertEqual(network.message, "Нет связи. Проверь интернет.")
        XCTAssertEqual(network.hint, "Книги никуда не делись — они хранятся на сервере.")
        XCTAssertEqual(
            AwardsContent.loadError(APIError(code: .server, message: "")).message,
            "Сервер не ответил. Попробуй ещё раз."
        )
    }

    @MainActor
    func testAnEmptyShelfOpensNothing() async {
        let model = AwardsModel(api: testServer(scenario: .empty))
        await model.load()
        XCTAssertEqual(model.content?.noneOpened, true)
        XCTAssertEqual(model.content?.closest, .first)
    }
}
