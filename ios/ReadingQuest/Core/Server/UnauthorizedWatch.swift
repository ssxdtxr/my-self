import Foundation

/// Passes every call through and reports `unauthorized`: the server no longer knows the session.
struct UnauthorizedWatch: QuestAPI {
    private let base: any QuestAPI
    private let report: @Sendable () -> Void

    init(_ base: any QuestAPI, report: @escaping @Sendable () -> Void) {
        self.base = base
        self.report = report
    }

    func getSummary() async throws -> Summary { try await watch { try await base.getSummary() } }
    func loadExample() async throws -> Summary { try await watch { try await base.loadExample() } }
    func listBooks(query: String?) async throws
        -> BookList { try await watch { try await base.listBooks(query: query) } }
    func previewBook(_ book: NewBook) async throws
        -> BookPreview { try await watch { try await base.previewBook(book) } }
    func addBook(_ book: NewBook) async throws -> AddBookResult { try await watch { try await base.addBook(book) } }
    func deleteBook(id: String) async throws { try await watch { try await base.deleteBook(id: id) } }
    func listAuthors() async throws -> [AuthorCard] { try await watch { try await base.listAuthors() } }
    func listAchievements() async throws -> [Achievement] { try await watch { try await base.listAchievements() } }

    private func watch<T>(_ run: () async throws -> T) async throws -> T {
        do {
            return try await run()
        } catch let error as APIError where error.code == .unauthorized {
            report()
            throw error
        }
    }
}
