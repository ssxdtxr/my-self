import Foundation

/// Seed shelves of the mock server. Pick one with `-scenario`.
/// Each scenario exists to show a state from the canvas boards.
enum Scenario: String, CaseIterable, Sendable {
    case demo, empty, newbie
    case streakLost = "streak-lost"
    case questsDone = "quests-done"
    case legend

    var label: String {
        switch self {
        case .demo: "Пример: 9 книг, серия 9 недель"
        case .empty: "Пустая полка"
        case .newbie: "Одна книга"
        case .streakLost: "Серия погасла"
        case .questsDone: "Квесты недели выполнены"
        case .legend: "Все медали, легендарный автор"
        }
    }

    /// Seed books without XP: the server works it out as if they were added in reading order.
    /// `idPrefix`: ids are "<prefix>-N", the scenario's name by default.
    func seedBooks(now: Date, idPrefix: String? = nil) -> [Rules.ShelfBook] {
        rows.enumerated().map { index, row in
            Rules.ShelfBook(
                id: "\(idPrefix ?? rawValue)-\(index + 1)", title: row.title, author: row.author, pages: row.pages,
                genre: row.genre, rating: row.rating,
                finishedAt: LocalDate.string(from: LocalDate.addingDays(-row.daysAgo, to: now))
            )
        }
    }

    private struct Row {
        var title: String
        var author: String
        var pages: Int
        var genre: Genre
        var rating: Int
        var daysAgo: Int

        init(_ title: String, _ author: String, _ pages: Int, _ genre: Genre, _ rating: Int, _ daysAgo: Int) {
            (self.title, self.author, self.pages, self.genre, self.rating, self.daysAgo) =
                (title, author, pages, genre, rating, daysAgo)
        }
    }

    private static let demoRows = [
        Row("Солярис", "Станислав Лем", 240, .fiction, 5, 56),
        Row("Непобедимый", "Станислав Лем", 224, .fiction, 4, 49),
        Row("Пикник на обочине", "Аркадий и Борис Стругацкие", 224, .fiction, 5, 42),
        Row("Трудно быть богом", "Аркадий и Борис Стругацкие", 256, .fiction, 5, 35),
        Row("Понедельник начинается в субботу", "Аркадий и Борис Стругацкие", 288, .fiction, 4, 28),
        Row("Левая рука тьмы", "Урсула Ле Гуин", 304, .fiction, 4, 21),
        Row("Преступление и наказание", "Фёдор Достоевский", 672, .classics, 4, 14),
        Row("Сто лет одиночества", "Габриэль Гарсиа Маркес", 416, .novel, 5, 7),
        Row("Мастер и Маргарита", "Михаил Булгаков", 480, .classics, 5, 0),
    ]

    private static let legendExtra = [
        Row("Улитка на склоне", "Аркадий и Борис Стругацкие", 304, .fiction, 5, 1),
        Row("Град обреченный", "Аркадий и Борис Стругацкие", 448, .fiction, 5, 2),
        Row("Убийство в «Восточном экспрессе»", "Агата Кристи", 256, .detective, 4, 3),
        Row("Sapiens", "Юваль Ной Харари", 512, .nonFiction, 4, 4),
        Row("Евгений Онегин", "Александр Пушкин", 320, .poetry, 5, 5),
    ]

    private var rows: [Row] {
        switch self {
        case .empty:
            []
        case .newbie:
            [Row("Маленький принц", "Антуан де Сент-Экзюпери", 96, .classics, 5, 1)]
        case .streakLost:
            // The same shelf, finished three weeks earlier: nothing this week or last week.
            Self.demoRows.map { Row($0.title, $0.author, $0.pages, $0.genre, $0.rating, $0.daysAgo + 21) }
        case .questsDone:
            // A second book today: this week has two books, a new author (Булгаков) and a 5★ book.
            Self.demoRows + [Row("Собачье сердце", "Михаил Булгаков", 160, .classics, 4, 0)]
        case .legend:
            Self.demoRows + Self.legendExtra
        case .demo:
            Self.demoRows
        }
    }
}
