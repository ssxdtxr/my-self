@testable import ReadingQuest
import XCTest

final class ShelfEmptyTests: XCTestCase {
    func testTheEmptyShelfAsOnTheBoard() {
        let notice = ShelfContent.emptyNotice
        XCTAssertEqual(ShelfContent.emptySubtitle, "Здесь соберутся все прочитанные книги")
        XCTAssertEqual(notice.title, "Полка пока пустая")
        XCTAssertEqual(
            notice.message, "Каждая книга встаёт сюда с обложкой, оценкой и опытом, который за неё начислен."
        )
        XCTAssertEqual(notice.action, "Добавить книгу")
        XCTAssertEqual(notice.secondaryAction, "Пример")
        XCTAssertEqual(notice.hint, "Добавляй книги, которые уже прочитал, хоть за прошлые годы: дату можно выбрать.")
    }

    @MainActor
    func testTheExampleFillsAnEmptyShelf() async {
        let model = ShelfModel(api: testServer(scenario: .empty))
        await model.load()
        XCTAssertEqual(model.content?.isEmpty, true)
        await model.loadExample()
        XCTAssertEqual(model.content?.rows.count, 9)
        XCTAssertNil(model.exampleError)
    }

    @MainActor
    func testAFailedExampleKeepsTheEmptyShelfAndSaysSo() async {
        let model = ShelfModel(api: testServer(scenario: .empty, fail: [.loadExample], failWith: .network))
        await model.load()
        await model.loadExample()
        XCTAssertEqual(model.content?.isEmpty, true)
        XCTAssertEqual(model.exampleError?.code, .network)
        model.dismissExampleError()
        XCTAssertNil(model.exampleError)
    }

    func testTheLoadErrorTexts() {
        let network = ShelfContent.loadError(APIError(code: .network, message: ""))
        XCTAssertEqual(network.title, "Не удалось открыть полку")
        XCTAssertEqual(network.message, "Нет связи. Проверь интернет.")
        XCTAssertEqual(network.hint, "Книги никуда не делись — они хранятся на сервере.")
        XCTAssertEqual(
            ShelfContent.loadError(APIError(code: .server, message: "")).message, "Сервер не ответил. Попробуй ещё раз."
        )
    }

    @MainActor
    func testRetryAfterAFailedLoad() async {
        var config = MockConfig(scenario: .demo, latency: 0, fail: [.listBooks], failWith: .network, persist: false)
        config.failTimes = 1
        let model = ShelfModel(api: MockQuestServer(config: config, now: { testNow }, storage: nil))
        await model.load()
        guard case .failed = model.state else { return XCTFail("ожидалась ошибка") }
        await model.retry()
        XCTAssertEqual(model.content?.rows.count, 9)
        XCTAssertFalse(model.isRetrying)
    }
}
