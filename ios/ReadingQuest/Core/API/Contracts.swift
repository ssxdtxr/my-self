/// Genres of the API contract (`docs/api.md`). Field names and JSON shapes of every model in this file are what
/// a backend sends.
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

/// A book to add: no `id`, no `xp` — the server gives both.
struct NewBook: Codable, Sendable, Equatable {
    var title: String
    var author: String
    var pages: Int
    var genre: Genre
    var rating: Int
    var finishedAt: String
}

/// POST /api/books/preview — what the book would give.
struct BookPreview: Codable, Sendable, Equatable {
    var xp: Int
    var newAuthor: Bool
}

struct LevelUp: Codable, Sendable, Equatable {
    var level: Int
    var title: String
}

/// What adding a book earned.
struct Reward: Codable, Sendable, Equatable {
    var xp: Int
    var levelUp: LevelUp?
    var newAuthor: Bool
    /// Names of the achievements this book unlocked.
    var unlocked: [String]

    enum CodingKeys: String, CodingKey { case xp, levelUp, newAuthor, unlocked }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(xp, forKey: .xp)
        try container.encode(levelUp, forKey: .levelUp) // `null`, not missing
        try container.encode(newAuthor, forKey: .newAuthor)
        try container.encode(unlocked, forKey: .unlocked)
    }
}

/// POST /api/books
struct AddBookResult: Codable, Sendable, Equatable {
    var book: Book
    var reward: Reward
}

/// GET /api/books?query= — newest first; `total` ignores the query.
struct BookList: Codable, Sendable, Equatable {
    var items: [Book]
    var total: Int
}

enum RarityTone: String, Codable, Sendable {
    case common, rare, epic, legendary
}

/// An author card's rarity by the number of their books.
struct Rarity: Codable, Sendable, Equatable {
    var name: String
    var tone: RarityTone
    /// Books left to the next rarity, 0 at the top.
    var toNext: Int
    var nextName: String?
    /// 0–1 towards the next rarity.
    var progress: Double
}

/// GET /api/authors — most books first, then by name.
struct AuthorCard: Codable, Sendable, Equatable, Identifiable {
    var key: String
    var name: String
    var count: Int
    var rarity: Rarity

    var id: String { key }
}

enum AchievementID: String, Codable, Sendable {
    case first, worm, collector, loyal, marathon, omnivore, heavy, streak, legend
}

/// GET /api/achievements — all nine, locked ones included.
struct Achievement: Codable, Sendable, Equatable, Identifiable {
    var id: AchievementID
    var name: String
    var description: String
    var current: Int
    var goal: Int
    var unlocked: Bool
}
