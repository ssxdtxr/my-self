/// The operations the app calls. The mock server implements it today; an HTTP client will later.
/// More operations join as their screens are built (ticket 011).
protocol QuestAPI: Sendable {
    func getSummary() async throws -> Summary
}

/// Names of the API operations, as in `src/shared/api/types.ts`; `-fail` lists them.
enum APIOperation: String, CaseIterable, Sendable {
    case getSummary, listBooks, previewBook, addBook, deleteBook, listAuthors, listAchievements
}
