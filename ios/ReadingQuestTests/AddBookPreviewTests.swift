@testable import ReadingQuest
import XCTest

final class AddBookPreviewTests: XCTestCase {
    @MainActor
    private func model(_ api: PreviewAPI, _ clock: ManualSleeper) -> AddBookModel {
        AddBookModel(api: api, now: { testNow }, sleep: { await clock.sleep($0) })
    }

    @MainActor
    private func fill(_ model: AddBookModel, pages: String = "688", author: String = "Фрэнк Герберт") {
        model.title = "Дюна"
        model.author = author
        model.pages = pages
    }

    @MainActor
    func testAskForThePreviewOnlyAfterThePause() async {
        let api = PreviewAPI()
        let clock = ManualSleeper()
        let model = model(api, clock)
        fill(model)
        await settle()
        let early = await api.requests
        XCTAssertEqual(early, [], "nothing before the pause")
        await clock.release()
        await eventually { await !api.requests.isEmpty }
        let requests = await api.requests
        XCTAssertEqual(requests.map(\.pages), [688])
        XCTAssertEqual(AddBookModel.previewDelay, .milliseconds(300))
    }

    @MainActor
    func testQuickChangesSendOneRequestForTheLastDraft() async {
        let api = PreviewAPI()
        let clock = ManualSleeper()
        let model = model(api, clock)
        fill(model, pages: "6")
        model.pages = "68"
        model.pages = "688"
        await clock.waitForPending(3) // every change started a task; the first two were cancelled
        await clock.release()
        await eventually { await !api.requests.isEmpty }
        await settle()
        let requests = await api.requests
        XCTAssertEqual(requests.map(\.pages), [688])
    }

    @MainActor
    func testTheButtonShowsTheXPAndTheNewAuthorHint() async {
        let api = PreviewAPI()
        let clock = ManualSleeper()
        let model = model(api, clock)
        fill(model)
        XCTAssertEqual(model.saveTitle, "Поставить на полку")
        await settle()
        await clock.release()
        await settle()
        await api.answerAll()
        await settle()
        XCTAssertEqual(model.saveTitle, "Поставить на полку · +688 XP")
        XCTAssertEqual(model.newAuthorHint, "Новый автор! Откроется карточка в коллекции")
    }

    @MainActor
    func testAKnownAuthorHasNoHint() async {
        let api = PreviewAPI()
        let clock = ManualSleeper()
        let model = model(api, clock)
        fill(model, author: "Лем")
        await settle()
        await clock.release()
        await settle()
        await api.answerAll()
        await settle()
        XCTAssertNil(model.newAuthorHint)
        XCTAssertEqual(model.saveTitle, "Поставить на полку · +688 XP")
    }

    @MainActor
    func testTheOldNumberStaysWhileRecountingAndALateAnswerIsDropped() async {
        let api = PreviewAPI()
        let clock = ManualSleeper()
        let model = model(api, clock)
        fill(model, pages: "100")
        await settle()
        await clock.release()
        await settle()
        await api.answerAll()
        await settle()
        XCTAssertEqual(model.saveTitle, "Поставить на полку · +100 XP")

        model.pages = "200" // asked, answer held back
        await settle()
        await clock.release()
        await settle()
        model.pages = "300" // the answer for 200 is now stale
        await settle()
        XCTAssertEqual(model.saveTitle, "Поставить на полку · +100 XP", "the old number, no flicker")
        await api.answerFirst() // 200 arrives late
        await settle()
        XCTAssertEqual(model.saveTitle, "Поставить на полку · +100 XP", "a stale answer is not shown")
        await clock.release()
        await settle()
        await api.answerAll()
        await eventually { model.saveTitle.hasSuffix("+300 XP") }
        XCTAssertEqual(model.saveTitle, "Поставить на полку · +300 XP")
    }

    @MainActor
    func testNoPreviewUntilTheFieldsAreFilled() async {
        let api = PreviewAPI()
        let clock = ManualSleeper()
        let model = model(api, clock)
        model.title = "Дюна"
        model.pages = "688"
        await settle()
        let pending = await clock.pending
        XCTAssertEqual(pending, 0, "no author: nothing scheduled")
        XCTAssertEqual(model.saveTitle, "Поставить на полку")
    }

    @MainActor
    func testEmptyingAFieldDropsTheNumber() async {
        let api = PreviewAPI()
        let clock = ManualSleeper()
        let model = model(api, clock)
        fill(model)
        await settle()
        await clock.release()
        await settle()
        await api.answerAll()
        await settle()
        model.author = ""
        XCTAssertEqual(model.saveTitle, "Поставить на полку")
        XCTAssertNil(model.newAuthorHint)
    }

    @MainActor
    func testAFailedPreviewShowsNoNumberAndSavingStillWorks() async {
        let api = PreviewAPI()
        await api.setFailing(true)
        let clock = ManualSleeper()
        let model = model(api, clock)
        fill(model)
        await settle()
        await clock.release()
        await settle()
        await api.answerAll()
        await settle()
        XCTAssertEqual(model.saveTitle, "Поставить на полку")
        XCTAssertTrue(model.canSave)
    }

    @MainActor
    func testTheMockGivesDune296AsOnTheBoard() async throws {
        let model = AddBookModel(api: testServer(), now: { testNow }, sleep: { _ in })
        fill(model)
        model.finishedAt = localDate(2026, 12, 15)
        for _ in 0 ..< 50 where model.saveTitle == "Поставить на полку" {
            try await Task.sleep(for: .milliseconds(10))
        }
        XCTAssertEqual(model.saveTitle, "Поставить на полку · +296 XP")
        XCTAssertNotNil(model.newAuthorHint)
    }
}
