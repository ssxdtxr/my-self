@testable import ReadingQuest
import XCTest

/// Signs in as anyone; «занято» is taken, «wrong-pass» is a wrong password.
private struct FakeAccounts: AccountAPI {
    func register(server: URL, name: String, password _: String) async throws -> AccountSession {
        if name == "занято" { throw APIError(code: .validation, message: "Это имя уже занято") }
        return AccountSession(server: server, name: name, token: "new-\(name)")
    }

    func login(server: URL, name: String, password: String) async throws -> AccountSession {
        if password == "wrong-pass" { throw APIError(code: .unauthorized, message: "Неверное имя или пароль") }
        return AccountSession(server: server, name: name, token: "token-\(name)")
    }

    func logout(_: AccountSession) async {}
}

final class AccountTests: XCTestCase {
    private let server = URL(string: "https://quest.example.com") ?? URL(fileURLWithPath: "/")
    private let offline = testServer(scenario: .empty)

    @MainActor
    private func account(store: SessionStore = MemorySessionStore()) -> Account {
        Account(offline: offline, store: store, accounts: FakeAccounts()) { session, _ in
            testServer(scenario: session.name == "lena" ? .newbie : .demo)
        }
    }

    @MainActor
    func testStartsOfflineWithoutASession() async throws {
        let account = account()
        XCTAssertNil(account.session)
        XCTAssertEqual(account.buttonLabel, "Аккаунт")
        let books = try await account.api.getSummary().bookCount
        XCTAssertEqual(books, 0)
    }

    @MainActor
    func testSigningInSwitchesTheAPIAndRemembersTheSession() async throws {
        let store = MemorySessionStore()
        let account = account(store: store)
        account.sheetShown = true
        try await account.signIn(server: server, name: "lena", password: "secret-123", creating: false)
        XCTAssertEqual(account.session?.name, "lena")
        XCTAssertEqual(account.generation, 1)
        XCTAssertFalse(account.sheetShown, "the sheet closes")
        XCTAssertEqual(account.buttonLabel, "Аккаунт: lena")
        let books = try await account.api.getSummary().bookCount
        XCTAssertEqual(books, 1)
        XCTAssertEqual(store.load()?.token, "token-lena")

        let next = self.account(store: store)
        XCTAssertEqual(next.session?.name, "lena", "the next launch starts signed in")
    }

    @MainActor
    func testAFailedSignInStaysOffline() async {
        let account = account()
        do {
            try await account.signIn(server: server, name: "lena", password: "wrong-pass", creating: false)
            XCTFail("should throw")
        } catch {
            XCTAssertEqual(error as? APIError, APIError(code: .unauthorized, message: "Неверное имя или пароль"))
        }
        XCTAssertNil(account.session)
        XCTAssertEqual(account.generation, 0)
    }

    @MainActor
    func testSigningOutGoesBackToThePhone() async throws {
        let store = MemorySessionStore()
        let account = account(store: store)
        try await account.signIn(server: server, name: "lena", password: "secret-123", creating: true)
        XCTAssertEqual(account.session?.token, "new-lena")
        await account.signOut()
        XCTAssertNil(account.session)
        XCTAssertNil(store.load())
        XCTAssertEqual(account.generation, 2)
        let books = try await account.api.getSummary().bookCount
        XCTAssertEqual(books, 0)
    }

    @MainActor
    func testAnExpiredSessionAsksToSignInAgain() async throws {
        let store = MemorySessionStore()
        let account = account(store: store)
        try await account.signIn(server: server, name: "lena", password: "secret-123", creating: false)
        account.expire(token: "someone-else")
        XCTAssertNotNil(account.session, "a stale report from an old session changes nothing")
        account.expire(token: "token-lena")
        XCTAssertNil(account.session)
        XCTAssertNil(store.load())
        XCTAssertTrue(account.sheetShown)
        XCTAssertEqual(account.notice, "Войди в аккаунт заново")
        XCTAssertEqual(account.generation, 2)
    }
}

final class AccountFormTests: XCTestCase {
    @MainActor
    private func form(_ account: Account? = nil) -> AccountForm {
        AccountForm(account: account ?? Account(
            offline: testServer(scenario: .empty), store: MemorySessionStore(), accounts: FakeAccounts()
        ) { _, _ in testServer() })
    }

    @MainActor
    func testButtonsWaitForEveryField() {
        let form = form()
        XCTAssertFalse(form.canSubmit)
        form.server = "quest.example.com"
        form.name = "lena"
        XCTAssertFalse(form.canSubmit)
        form.password = "secret-123"
        XCTAssertTrue(form.canSubmit)
        form.name = "  "
        XCTAssertFalse(form.canSubmit)
    }

    @MainActor
    func testABadAddressIsCaughtHere() async {
        let form = form()
        (form.server, form.name, form.password) = ("не адрес", "lena", "secret-123")
        await form.submit(creating: false)
        XCTAssertEqual(form.error, "Проверь адрес сервера")
    }

    @MainActor
    func testTheServersTextIsShownAndTheInputKept() async {
        let form = form()
        (form.server, form.name, form.password) = ("quest.example.com", "занято", "secret-123")
        await form.submit(creating: true)
        XCTAssertEqual(form.error, "Это имя уже занято")
        XCTAssertEqual(form.name, "занято")
        XCTAssertEqual(form.password, "secret-123")
        XCTAssertFalse(form.isWorking)
    }

    @MainActor
    func testASignInTrimsTheName() async {
        let account = Account(
            offline: testServer(scenario: .empty), store: MemorySessionStore(), accounts: FakeAccounts()
        ) { _, _ in testServer() }
        let form = form(account)
        (form.server, form.name, form.password) = (" quest.example.com/ ", " lena ", "secret-123")
        await form.submit(creating: false)
        XCTAssertNil(form.error)
        XCTAssertEqual(account.session?.name, "lena")
        XCTAssertEqual(account.session?.server.absoluteString, "https://quest.example.com")
    }

    @MainActor
    func testTheNoticeOfAnExpiredSessionShowsFirst() {
        let account = Account(
            offline: testServer(scenario: .empty), store: MemorySessionStore(), accounts: FakeAccounts()
        ) { _, _ in testServer() }
        account.expire(token: nil)
        XCTAssertNil(account.notice, "nothing to expire while offline")
    }
}

final class UnauthorizedWatchTests: XCTestCase {
    @MainActor
    func testReportsUnauthorizedAndPassesEverythingElse() async throws {
        var config = MockConfig(
            scenario: .demo,
            latency: 0,
            fail: [.listAuthors],
            failWith: .unauthorized,
            persist: false
        )
        config.failTimes = 1
        let reported = expectation(description: "reported")
        let api = UnauthorizedWatch(MockQuestServer(config: config, now: { testNow }, storage: nil)) {
            reported.fulfill()
        }
        let books = try await api.getSummary().bookCount
        XCTAssertEqual(books, 9)
        do {
            _ = try await api.listAuthors()
            XCTFail("should throw")
        } catch {
            XCTAssertEqual(error as? APIError, APIError(code: .unauthorized, message: "Войди в аккаунт заново"))
        }
        await fulfillment(of: [reported], timeout: 1)
    }
}
