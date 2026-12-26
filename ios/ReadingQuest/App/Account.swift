import Foundation
import SwiftUI

/// Who the reader is to the app: nobody (books on the phone, the in-app mock) or signed in to a server.
/// Signing in or out swaps the API and bumps `generation`, which rebuilds the shell so every tab loads anew.
@Observable
@MainActor
final class Account {
    typealias MakeAPI = @Sendable (AccountSession, _ onUnauthorized: @escaping @Sendable () -> Void) -> any QuestAPI

    private(set) var session: AccountSession?
    private(set) var api: any QuestAPI
    /// Bumped whenever `api` changes.
    private(set) var generation = 0
    var sheetShown = false
    /// Why the sheet came up on its own: «Войди в аккаунт заново».
    private(set) var notice: String?

    let accounts: any AccountAPI
    private let offline: any QuestAPI
    private let store: any SessionStore
    private let makeAPI: MakeAPI

    init(offline: any QuestAPI, store: any SessionStore, accounts: any AccountAPI, makeAPI: @escaping MakeAPI) {
        self.offline = offline
        self.store = store
        self.accounts = accounts
        self.makeAPI = makeAPI
        api = offline
        session = store.load()
        api = currentAPI()
    }

    /// For VoiceOver and the header button.
    var buttonLabel: String {
        session.map { "Аккаунт: \($0.name)" } ?? "Аккаунт"
    }

    func signIn(server: URL, name: String, password: String, creating: Bool) async throws {
        let session = creating
            ? try await accounts.register(server: server, name: name, password: password)
            : try await accounts.login(server: server, name: name, password: password)
        store.save(session)
        notice = nil
        switchTo(session)
        sheetShown = false
    }

    func signOut() async {
        if let session { await accounts.logout(session) }
        store.clear()
        switchTo(nil)
        sheetShown = false
    }

    /// The server refused the session with `token`; a report about an older session changes nothing.
    func expire(token: String?) {
        guard let session, session.token == token else { return }
        store.clear()
        switchTo(nil)
        notice = "Войди в аккаунт заново"
        sheetShown = true
    }

    func openSheet() {
        sheetShown = true
    }

    private func switchTo(_ session: AccountSession?) {
        self.session = session
        api = currentAPI()
        generation += 1
    }

    private func currentAPI() -> any QuestAPI {
        guard let session else { return offline }
        let token = session.token
        let owner = WeakAccount(self)
        return makeAPI(session) {
            Task { @MainActor in owner.account?.expire(token: token) }
        }
    }
}

/// Lets a background report reach the account without keeping it alive.
private final class WeakAccount: @unchecked Sendable {
    weak var account: Account?

    init(_ account: Account) {
        self.account = account
    }
}

extension Account {
    /// The real thing: the Keychain and the HTTP server. `-account mock` signs in without a server (UI tests):
    /// `-session <name>` starts signed in, `-accountScenario` picks the signed-in reader's shelf (`newbie`),
    /// `-accountFail unauthorized` makes that shelf refuse the session.
    static func launch(
        arguments: [String] = ProcessInfo.processInfo.arguments,
        offline: any QuestAPI,
        now: @escaping @Sendable () -> Date
    ) -> Account {
        let values = MockConfig.values(in: arguments)
        guard values["account"] == "mock" else {
            return Account(
                offline: offline,
                store: KeychainSessionStore(),
                accounts: HTTPAccountAPI()
            ) { session, expired in
                UnauthorizedWatch(HTTPQuestAPI(server: session.server, token: session.token, now: now), report: expired)
            }
        }
        // Each test starts with an empty address field, whatever an earlier run typed.
        AccountForm.lastServer = ""
        var config = MockConfig(arguments: arguments)
        config.scenario = values["accountScenario"].flatMap(Scenario.init(rawValue:)) ?? .newbie
        config.persist = false
        config.fail = []
        if let failure = values["accountFail"].flatMap(MockFailure.init(rawValue:)) {
            config.fail = Set(APIOperation.allCases)
            config.failWith = failure
        }
        let server = URL(string: "https://quest.example.com") ?? URL(fileURLWithPath: "/")
        let store = MemorySessionStore(
            values["session"]
                .map { AccountSession(server: server, name: $0, token: "mock-\($0)") }
        )
        let mockConfig = config
        return Account(
            offline: offline,
            store: store,
            accounts: MockAccountAPI(latency: config.latency)
        ) { _, expired in
            UnauthorizedWatch(MockQuestServer(config: mockConfig, now: now, storage: nil), report: expired)
        }
    }
}
