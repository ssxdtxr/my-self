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
