@testable import ReadingQuest
import XCTest

final class HomeModelTests: XCTestCase {
    @MainActor
    func testLoadsTheSummary() async throws {
        let model = HomeModel(api: testServer(), now: { testNow })
        XCTAssertEqual(model.state, .loading)
        await model.load()
        guard case let .loaded(content) = model.state else {
            return XCTFail("ожидалась загруженная главная, а не \(model.state)")
        }
        XCTAssertEqual(content.level.title, "Архивариус")
        XCTAssertEqual(content.today, "Среда, 16 декабря")
    }

    @MainActor
    func testFailureIsKept() async {
        let model = HomeModel(api: testServer(fail: [.getSummary], failWith: .network), now: { testNow })
        await model.load()
        XCTAssertEqual(model.state, .failed(APIError(code: .network, message: "Нет соединения с сервером")))
    }
}
