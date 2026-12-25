import Foundation

/// What the collection shows (board «3 · Коллекция авторов»): a card per author, in the server's order.
struct AuthorsContent: Equatable {
    struct Card: Equatable, Identifiable {
        var id: String
        var name: String
        /// «АБ»
        var initials: String
        var tone: RarityTone
        /// «Эпическая»
        var rarity: String
        /// «3 кн.»
        var count: String
        /// 0–1 towards the next rarity, 1 at the top.
        var progress: Double
        /// «До «Легендарная»: ещё 2 кн.» or «Высшая редкость».
        var next: String
        var accessibilityLabel: String
    }

    static let subtitle =
        "Каждая новая книга автора повышает редкость карточки: 2 — редкая, 3 — эпическая, 5 — легендарная."
    static let top = "Высшая редкость"

    var cards: [Card]

    var isEmpty: Bool { cards.isEmpty }

    init(cards: [AuthorCard]) {
        self.cards = cards.map(Self.card)
    }

    /// First letters of the first two words, «и» left out: «Аркадий и Борис Стругацкие» → «АБ».
    static func initials(_ name: String) -> String {
        name.split(whereSeparator: \.isWhitespace)
            .filter { $0.lowercased() != "и" }
            .prefix(2)
            .compactMap { $0.first.map { String($0).uppercased() } }
            .joined()
    }

    private static let bookForms = PluralForms("книга", "книги", "книг")

    private static func card(_ author: AuthorCard) -> Card {
        let rarity = author.rarity
        let atTop = rarity.nextName == nil || rarity.toNext <= 0
        let next = atTop ? top : "До «\(rarity.nextName ?? "")»: ещё \(rarity.toNext) кн."
        let spokenNext = atTop
            ? top
            : "До «\(rarity.nextName ?? "")» ещё \(rarity.toNext) \(Format.plural(rarity.toNext, bookForms))"
        return Card(
            id: author.key,
            name: author.name,
            initials: initials(author.name),
            tone: rarity.tone,
            rarity: rarity.name,
            count: "\(author.count) кн.",
            progress: atTop ? 1 : min(max(rarity.progress, 0), 1),
            next: next,
            accessibilityLabel: "\(author.name). \(rarity.name) карточка, "
                + "\(author.count) \(Format.plural(author.count, bookForms)). \(spokenNext)"
        )
    }
}

extension AuthorsContent {
    /// A rarity in the empty collection's legend (board «16»).
    struct LegendItem: Equatable {
        var name: String
        var books: String
        var tone: RarityTone
    }

    static let emptyNotice = HomeContent.Notice(
        title: "Коллекция ждёт первую карточку",
        message: "Карточка автора появится вместе с первой его книгой. Дальше она растёт сама, книга за книгой.",
        action: "Добавить книгу",
        secondaryAction: nil,
        hint: "Новый автор сразу приносит +\(Rules.newAuthorBonus) XP бонусом."
    )

    static let legend = [
        LegendItem(name: "Обычная", books: "1 книга автора", tone: .common),
        LegendItem(name: "Редкая", books: "2 книги автора", tone: .rare),
        LegendItem(name: "Эпическая", books: "3 книги автора", tone: .epic),
        LegendItem(name: "Легендарная", books: "5 книг автора", tone: .legendary),
    ]

    static func loadError(_ error: APIError) -> HomeErrorContent {
        HomeErrorContent(
            error: error, title: "Не удалось открыть коллекцию",
            hint: "Книги никуда не делись — они хранятся на сервере."
        )
    }
}
