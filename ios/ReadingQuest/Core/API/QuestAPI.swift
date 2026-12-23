/// The operations the app calls. The mock server implements it today; an HTTP client will later.
/// More operations join as their screens are built (ticket 011).
protocol QuestAPI: Sendable {
    func getSummary() async throws -> Summary
    /// Replaces all the reader's books with the example shelf; returns the new summary.
    func loadExample() async throws -> Summary
}

/// Names of the API operations (docs/api.md); `-fail` lists them.
enum APIOperation: String, CaseIterable, Sendable {
    case getSummary, loadExample, listBooks, previewBook, addBook, deleteBook, listAuthors, listAchievements
}
