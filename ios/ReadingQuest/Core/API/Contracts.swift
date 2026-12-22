/// The API contract, mirroring `src/shared/api/contracts.ts` (the source of truth, see docs/api.md).
/// Field names and JSON shapes are the same, so a real backend can serve both apps.

enum Genre: String, Codable, Sendable, CaseIterable {
    case fiction = "Фантастика"
    case classics = "Классика"
    case novel = "Роман"
    case detective = "Детектив"
    case nonFiction = "Нон-фикшн"
    case poetry = "Поэзия"
}

struct Book: Codable, Sendable, Equatable, Identifiable {
    var id: String
    var title: String
    var author: String
    var pages: Int
    var genre: Genre
    /// 1–5
    var rating: Int
    /// Local date, YYYY-MM-DD
    var finishedAt: String
    /// XP the book brought when it was added (book, new author, quests). Set by the server.
    var xp: Int
}

enum QuestID: String, Codable, Sendable {
    case twoBooks, newAuthor, fiveStars
}

struct Quest: Codable, Sendable, Equatable, Identifiable {
    var id: QuestID
    var title: String
    var goal: Int
    var current: Int
    var reward: Int
    var done: Bool
}

struct WeekMark: Codable, Sendable, Equatable {
    /// Monday of the week, YYYY-MM-DD
    var week: String
    var active: Bool
}

/// GET /api/summary — everything the home screen shows.
struct Summary: Codable, Sendable, Equatable {
    var xp: Int
    var level: Int
    var levelTitle: String
    var xpIntoLevel: Int
    var xpPerLevel: Int
    var bookCount: Int
    var authorCount: Int
    var pages: Int
    var genreCount: Int
    var weekStreak: Int
    /// Last 8 weeks, oldest first.
    var recentWeeks: [WeekMark]
    var quests: [Quest]
    /// Up to 3 newest books (by finish date), newest first.
    var recentBooks: [Book]
    /// Monday the weekly quests start over, YYYY-MM-DD.
    var questsResetAt: String
}
