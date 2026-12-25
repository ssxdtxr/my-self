@testable import ReadingQuest
import XCTest

final class AuthorsContentTests: XCTestCase {
    private func card(_ name: String, _ count: Int) -> AuthorCard {
        AuthorCard(key: name.lowercased(), name: name, count: count, rarity: Rules.rarity(count: count))
    }

    func testInitials() {
        XCTAssertEqual(AuthorsContent.initials("Аркадий и Борис Стругацкие"), "АБ")
        XCTAssertEqual(AuthorsContent.initials("Станислав Лем"), "СЛ")
        XCTAssertEqual(AuthorsContent.initials("Габриэль Гарсиа Маркес"), "ГГ")
        XCTAssertEqual(AuthorsContent.initials("гомер"), "Г")
        XCTAssertEqual(AuthorsContent.initials("  "), "")
    }

    func testAnEpicCardAsOnTheBoard() throws {
        let card = try XCTUnwrap(AuthorsContent(cards: [card("Аркадий и Борис Стругацкие", 3)]).cards.first)
        XCTAssertEqual(card.initials, "АБ")
        XCTAssertEqual(card.tone, .epic)
        XCTAssertEqual(card.rarity, "Эпическая")
        XCTAssertEqual(card.count, "3 кн.")
        XCTAssertEqual(card.progress, 0.6, accuracy: 0.001)
        XCTAssertEqual(card.next, "До «Легендарная»: ещё 2 кн.")
        XCTAssertEqual(
            card.accessibilityLabel,
            "Аркадий и Борис Стругацкие. Эпическая карточка, 3 книги. До «Легендарная» ещё 2 книги"
        )
    }

    func testACommonCardSpeaksInTheSingular() throws {
        let card = try XCTUnwrap(AuthorsContent(cards: [card("Михаил Булгаков", 1)]).cards.first)
        XCTAssertEqual(card.next, "До «Редкая»: ещё 1 кн.")
        XCTAssertEqual(card.accessibilityLabel, "Михаил Булгаков. Обычная карточка, 1 книга. До «Редкая» ещё 1 книга")
    }

    func testALegendaryCardHasNothingLeft() throws {
        let card = try XCTUnwrap(AuthorsContent(cards: [card("Лев Толстой", 5)]).cards.first)
        XCTAssertEqual(card.tone, .legendary)
        XCTAssertEqual(card.progress, 1)
        XCTAssertEqual(card.next, "Высшая редкость")
        XCTAssertEqual(card.accessibilityLabel, "Лев Толстой. Легендарная карточка, 5 книг. Высшая редкость")
    }

    func testTheSubtitle() {
        XCTAssertEqual(
            AuthorsContent.subtitle,
            "Каждая новая книга автора повышает редкость карточки: 2 — редкая, 3 — эпическая, 5 — легендарная."
        )
    }
}

final class AuthorsModelTests: XCTestCase {
    @MainActor
    func testLoadsTheDemoCollectionInTheServersOrder() async throws {
        let model = AuthorsModel(api: testServer())
        XCTAssertEqual(model.state, .loading)
        await model.load()
        let content = try XCTUnwrap(model.content)
        XCTAssertEqual(content.cards.first?.name, "Аркадий и Борис Стругацкие")
        XCTAssertEqual(content.cards.first?.rarity, "Эпическая")
        XCTAssertEqual(content.cards.count, 6)
    }

    @MainActor
    func testAFailureIsKeptAndARefreshKeepsTheCards() async {
        let failing = AuthorsModel(api: testServer(fail: [.listAuthors], failWith: .network))
        await failing.load()
        XCTAssertEqual(failing.state, .failed(APIError(code: .network, message: "Нет соединения с сервером")))

        var config = MockConfig(scenario: .demo, latency: 0, fail: [.listAuthors], failWith: .network, persist: false)
        config.failAfter = 1
        let model = AuthorsModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil))
        await model.load()
        let before = model.content
        XCTAssertNotNil(before)
        await model.refresh()
        XCTAssertEqual(model.content, before)
    }
}

final class RarityStyleTests: XCTestCase {
    func testEachToneHasItsBadge() {
        XCTAssertEqual(RarityTone.common.icon, .rarityCommon)
        XCTAssertEqual(RarityTone.rare.icon, .rarityRare)
        XCTAssertEqual(RarityTone.epic.icon, .rarityEpic)
        XCTAssertEqual(RarityTone.legendary.icon, .rarityLegendary)
    }

    func testOnlyRareAndAboveShine() {
        XCTAssertFalse(RarityTone.common.hasFoil)
        XCTAssertTrue(RarityTone.rare.hasFoil)
        XCTAssertTrue(RarityTone.epic.hasFoil)
        XCTAssertTrue(RarityTone.legendary.hasFoil)
    }

    func testTheCardsFlipInOneAfterAnother() {
        XCTAssertEqual(AuthorCardMotion.delay(index: 0), 0, accuracy: 0.001)
        XCTAssertEqual(AuthorCardMotion.delay(index: 3), 0.165, accuracy: 0.001)
        XCTAssertEqual(AuthorCardMotion.monogramDelay(index: 0), 0.45, accuracy: 0.001)
        XCTAssertEqual(AuthorCardMotion.foilTurn, 3.2)
    }
}

final class AuthorsEmptyTests: XCTestCase {
    func testTheEmptyCollectionAsOnTheBoard() {
        let notice = AuthorsContent.emptyNotice
        XCTAssertEqual(notice.title, "Коллекция ждёт первую карточку")
        XCTAssertEqual(
            notice.message,
            "Карточка автора появится вместе с первой его книгой. Дальше она растёт сама, книга за книгой."
        )
        XCTAssertEqual(notice.action, "Добавить книгу")
        XCTAssertNil(notice.secondaryAction)
        XCTAssertEqual(notice.hint, "Новый автор сразу приносит +40 XP бонусом.")
    }

    func testTheRarityLegend() {
        XCTAssertEqual(AuthorsContent.legend.map(\.name), ["Обычная", "Редкая", "Эпическая", "Легендарная"])
        XCTAssertEqual(
            AuthorsContent.legend.map(\.books),
            ["1 книга автора", "2 книги автора", "3 книги автора", "5 книг автора"]
        )
        XCTAssertEqual(AuthorsContent.legend.map(\.tone), [.common, .rare, .epic, .legendary])
    }

    func testTheLoadErrorTexts() {
        let network = AuthorsContent.loadError(APIError(code: .network, message: ""))
        XCTAssertEqual(network.title, "Не удалось открыть коллекцию")
        XCTAssertEqual(network.message, "Нет связи. Проверь интернет.")
        XCTAssertEqual(network.hint, "Книги никуда не делись — они хранятся на сервере.")
        XCTAssertEqual(
            AuthorsContent.loadError(APIError(code: .server, message: "")).message,
            "Сервер не ответил. Попробуй ещё раз."
        )
    }

    @MainActor
    func testAnEmptyShelfHasNoCards() async {
        let model = AuthorsModel(api: testServer(scenario: .empty))
        await model.load()
        XCTAssertEqual(model.content?.isEmpty, true)
    }

    @MainActor
    func testRetryAfterAFailedLoad() async {
        var config = MockConfig(scenario: .demo, latency: 0, fail: [.listAuthors], failWith: .network, persist: false)
        config.failTimes = 1
        let model = AuthorsModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil))
        await model.load()
        guard case .failed = model.state else { return XCTFail("ожидалась ошибка") }
        await model.retry()
        XCTAssertEqual(model.content?.cards.count, 6)
        XCTAssertFalse(model.isRetrying)
    }
}
