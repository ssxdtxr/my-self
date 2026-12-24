@testable import ReadingQuest
import XCTest

final class AddBookErrorTests: XCTestCase {
    @MainActor
    private func filled(_ server: MockQuestServer) -> AddBookModel {
        let model = AddBookModel(api: server, now: { testNow }, sleep: { _ in })
        model.title = "Дюна"
        model.author = "Фрэнк Герберт"
        model.pages = "688"
        return model
    }

    @MainActor
    func testTextsByErrorCode() async {
        let cases: [(MockFailure, String)] = [
            (.network, "Нет связи. Проверь интернет. Всё, что ты ввёл, на месте."),
            (.unavailable, "Сервер не ответил. Всё, что ты ввёл, на месте."),
            (.server, "Сервер не ответил. Всё, что ты ввёл, на месте."),
        ]
        for (failure, message) in cases {
            let model = filled(testServer(fail: [.addBook], failWith: failure))
            await model.save()
            XCTAssertEqual(model.saveError, AddBookModel.SaveError(
                title: "Книга не сохранилась", message: message, canRetry: true
            ))
            XCTAssertEqual(model.saveTitle, "Повторить сохранение")
            XCTAssertEqual(model.title, "Дюна", "what was typed stays")
            XCTAssertTrue(model.canSave)
        }
    }

    @MainActor
    func testRetryAfterAFailureSaves() async throws {
        let config = MockConfig(
            scenario: .demo, latency: 0, fail: [.addBook], failWith: .network, failTimes: 1, persist: false
        )
        let model = filled(MockQuestServer(config: config, now: { testNow }, storage: nil))
        await model.save()
        XCTAssertNotNil(model.saveError)
        await model.save()
        guard case .saved = model.state else { return XCTFail("not saved: \(model.state)") }
        XCTAssertNil(model.saveError)
    }

    @MainActor
    func testAValidationErrorShowsTheServerTextAndGoesAwayOnEdit() async {
        let model = filled(testServer())
        model.pages = "20000"
        await model.save()
        XCTAssertEqual(model.saveError, AddBookModel.SaveError(
            title: "Книга не сохранилась", message: "Страниц: от 1 до 10 000", canRetry: false
        ))
        XCTAssertTrue(model.saveTitle.hasPrefix("Поставить на полку"), "nothing to retry: fix the field")
        model.pages = "688"
        XCTAssertNil(model.saveError)
        XCTAssertEqual(model.state, .editing)
    }

    @MainActor
    func testANetworkErrorStaysWhileEditing() async {
        let model = filled(testServer(fail: [.addBook], failWith: .network))
        await model.save()
        model.rating = 5
        XCTAssertNotNil(model.saveError, "the reader still has to retry")
    }
}
