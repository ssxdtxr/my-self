/// The operations the app calls. The mock server implements it today; an HTTP client will later.
/// The contract is `docs/api.md`.
protocol QuestAPI: Sendable {
    func getSummary() async throws -> Summary
    /// Replaces all the reader's books with the example shelf; returns the new summary.
    func loadExample() async throws -> Summary
    /// Newest first, matching `query` in title or author; `total` counts the whole shelf.
    func listBooks(query: String?) async throws -> BookList
    /// What adding the book would give; nothing is saved.
    func previewBook(_ book: NewBook) async throws -> BookPreview
    /// Validates and saves the book; `validation` errors name the first bad field.
    func addBook(_ book: NewBook) async throws -> AddBookResult
    /// `not_found` if the book is already gone.
    func deleteBook(id: String) async throws
    func listAuthors() async throws -> [AuthorCard]
    func listAchievements() async throws -> [Achievement]
}

/// Names of the API operations (docs/api.md); `-fail` lists them.
enum APIOperation: String, CaseIterable, Sendable {
    case getSummary, loadExample, listBooks, previewBook, addBook, deleteBook, listAuthors, listAchievements
}
