import Foundation

/// The sign-in fields of «Аккаунт»: what was typed, the request in flight, the server's refusal.
@Observable
@MainActor
final class AccountForm {
    var server: String
    var name = ""
    var password = ""
    private(set) var isWorking = false
    /// What went wrong, in the server's words; the input stays.
    private(set) var error: String?

    private let account: Account

    init(account: Account, server: String = AccountForm.lastServer) {
        self.account = account
        self.server = server
    }

    var canSubmit: Bool {
        !isWorking && [server, name, password].allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    func submit(creating: Bool) async {
        guard canSubmit else { return }
        guard let url = ServerAddress.url(from: server) else {
            error = ServerAddress.invalid
            return
        }
        error = nil
        isWorking = true
        defer { isWorking = false }
        do {
            try await account.signIn(
                server: url, name: name.trimmingCharacters(in: .whitespaces), password: password, creating: creating
            )
            Self.lastServer = url.absoluteString
        } catch let failure as APIError {
            error = failure.message
        } catch {
            self.error = "Не получилось. Попробуй ещё раз."
        }
    }

    /// The address used last time, to fill the field in.
    static var lastServer: String {
        get { UserDefaults.standard.string(forKey: "account.lastServer") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "account.lastServer") }
    }
}
