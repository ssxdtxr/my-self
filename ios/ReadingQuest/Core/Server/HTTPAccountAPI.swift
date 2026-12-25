import Foundation

/// A signed-in reader: where their server is, their name as registered, the bearer token.
struct AccountSession: Codable, Equatable, Sendable {
    var server: URL
    var name: String
    var token: String
}

/// Signing up, in and out (docs/api.md, «Accounts and HTTP»).
protocol AccountAPI: Sendable {
    func register(server: URL, name: String, password: String) async throws -> AccountSession
    func login(server: URL, name: String, password: String) async throws -> AccountSession
    /// Best effort: the session is forgotten on the phone either way.
    func logout(_ session: AccountSession) async
}

struct HTTPAccountAPI: AccountAPI {
    var session: URLSession = .shared

    private struct Credentials: Encodable {
        var name: String
        var password: String
    }

    private struct Answer: Decodable {
        var token: String
        var name: String
    }

    func register(server: URL, name: String, password: String) async throws -> AccountSession {
        try await sign("api/auth/register", server: server, name: name, password: password)
    }

    func login(server: URL, name: String, password: String) async throws -> AccountSession {
        try await sign("api/auth/login", server: server, name: name, password: password)
    }

    func logout(_ account: AccountSession) async {
        let transport = HTTPTransport(
            server: account.server, session: session, headers: ["Authorization": "Bearer \(account.token)"]
        )
        try? await transport.send("POST", "api/auth/logout")
    }

    private func sign(_ path: String, server: URL, name: String, password: String) async throws -> AccountSession {
        let transport = HTTPTransport(server: server, session: session)
        let answer: Answer = try await transport.send("POST", path, body: Credentials(name: name, password: password))
        return AccountSession(server: server, name: answer.name, token: answer.token)
    }
}

/// The server address the reader typed, made into a URL.
enum ServerAddress {
    static let invalid = "Проверь адрес сервера"

    /// No scheme → https; no trailing slash; nil unless it is an http(s) address with a host.
    static func url(from text: String) -> URL? {
        var address = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty, !address.contains(" ") else { return nil }
        if !address.contains("://") { address = "https://" + address }
        while address.hasSuffix("/") {
            address.removeLast()
        }
        guard let components = URLComponents(string: address),
              let scheme = components.scheme?.lowercased(), ["http", "https"].contains(scheme),
              let host = components.host, !host.isEmpty
        else { return nil }
        return components.url
    }
}
