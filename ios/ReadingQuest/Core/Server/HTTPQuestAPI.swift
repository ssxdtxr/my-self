import Foundation

/// `QuestAPI` over the real server (`server/`, docs/api.md): the reader's token and their «today» go with each call.
struct HTTPQuestAPI: QuestAPI {
    private let transport: HTTPTransport
    private let now: @Sendable () -> Date
    private let onUnauthorized: @Sendable () -> Void

    init(
        server: URL,
        token: String,
        now: @escaping @Sendable () -> Date,
        session: URLSession = .shared,
        onUnauthorized: @escaping @Sendable () -> Void = {}
    ) {
        transport = HTTPTransport(server: server, session: session, headers: ["Authorization": "Bearer \(token)"])
        self.now = now
        self.onUnauthorized = onUnauthorized
    }

    func getSummary() async throws -> Summary {
        try await call { try await $0.send("GET", "api/summary") }
    }

    func loadExample() async throws -> Summary {
        try await call { try await $0.send("POST", "api/example") }
    }

    func listBooks(query: String?) async throws -> BookList {
        let items = query.map { [URLQueryItem(name: "query", value: $0)] } ?? []
        return try await call { try await $0.send("GET", "api/books", query: items) }
    }

    func previewBook(_ book: NewBook) async throws -> BookPreview {
        try await call { try await $0.send("POST", "api/books/preview", body: book) }
    }

    func addBook(_ book: NewBook) async throws -> AddBookResult {
        try await call { try await $0.send("POST", "api/books", body: book) }
    }

    func deleteBook(id: String) async throws {
        try await call { try await $0.send("DELETE", "api/books/\(id)") }
    }

    func listAuthors() async throws -> [AuthorCard] {
        try await call { try await $0.send("GET", "api/authors") }
    }

    func listAchievements() async throws -> [Achievement] {
        try await call { try await $0.send("GET", "api/achievements") }
    }

    /// Adds «today» and reports a dead session, then rethrows.
    private func call<T>(_ run: (HTTPTransport) async throws -> T) async throws -> T {
        var transport = transport
        transport.headers["X-Local-Date"] = LocalDate.string(from: now())
        do {
            return try await run(transport)
        } catch let error as APIError where error.code == .unauthorized {
            onUnauthorized()
            throw error
        }
    }
}
