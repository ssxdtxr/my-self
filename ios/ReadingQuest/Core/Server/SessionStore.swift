import Foundation
import Security

/// Where the signed-in session is kept between launches.
protocol SessionStore: Sendable {
    func load() -> AccountSession?
    func save(_ session: AccountSession)
    func clear()
}

/// The session in the Keychain, readable after the first unlock (the token is a secret).
struct KeychainSessionStore: SessionStore {
    var service = "app.readingquest.session"
    private let account = "session"

    init(service: String = "app.readingquest.session") {
        self.service = service
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    func load() -> AccountSession? {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(AccountSession.self, from: data)
    }

    func save(_ session: AccountSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        clear()
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    func clear() {
        SecItemDelete(query as CFDictionary)
    }
}

/// For tests and previews.
final class MemorySessionStore: SessionStore, @unchecked Sendable {
    private let lock = NSLock()
    private var session: AccountSession?

    init(_ session: AccountSession? = nil) {
        self.session = session
    }

    func load() -> AccountSession? {
        lock.withLock { session }
    }

    func save(_ session: AccountSession) {
        lock.withLock { self.session = session }
    }

    func clear() {
        lock.withLock { session = nil }
    }
}
