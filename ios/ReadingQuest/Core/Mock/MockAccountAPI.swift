import Foundation

/// Signing in without a server, for UI tests and demos (`-account mock`): anyone gets in, «занято» is taken,
/// the password «00000000» is wrong (digits: the simulator's secure field drops letters typed by UI tests).
struct MockAccountAPI: AccountAPI {
    var latency = 0

    func register(server: URL, name: String, password: String) async throws -> AccountSession {
        try await wait()
        if name.lowercased() == "занято" { throw APIError(code: .validation, message: "Это имя уже занято") }
        if password.count < 8 { throw APIError(code: .validation, message: "Пароль: не короче 8 символов") }
        return AccountSession(server: server, name: name, token: "mock-\(name)")
    }

    func login(server: URL, name: String, password: String) async throws -> AccountSession {
        try await wait()
        if password == "00000000" { throw APIError(code: .unauthorized, message: "Неверное имя или пароль") }
        return AccountSession(server: server, name: name, token: "mock-\(name)")
    }

    func logout(_: AccountSession) async {}

    private func wait() async throws {
        if latency > 0 { try await Task.sleep(for: .milliseconds(latency)) }
    }
}
