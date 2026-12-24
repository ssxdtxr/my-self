import Foundation

/// What the shelf shows (board «2 · Полка»): the summary line and a card per book, newest first.
struct ShelfContent: Equatable {
    struct Row: Equatable, Identifiable {
        var id: String
        var title: String
        var author: String
        var genre: Genre
        var initial: String
        /// «★★★★☆»
        var stars: String
        /// «480 стр.», «Классика», «15 дек.»
        var details: [String]
        var xp: String
        var accessibilityLabel: String
        var deleteLabel: String
    }

    /// «9 книг · 3 104 страницы · жанров: 3»
    var summary: String
    var rows: [Row]

    var isEmpty: Bool { rows.isEmpty }

    init(list: BookList) {
        let books = list.items
        let pages = books.reduce(0) { $0 + $1.pages }
        let genres = Set(books.map(\.genre)).count
        summary = [
            "\(books.count) \(Format.plural(books.count, PluralForms("книга", "книги", "книг")))",
            "\(Format.number(pages)) \(Format.plural(pages, Self.pageForms))",
            "жанров: \(genres)",
        ].joined(separator: " · ")
        rows = books.map(Self.row)
    }

    private static let pageForms = PluralForms("страница", "страницы", "страниц")

    private static func row(_ book: Book) -> Row {
        let rating = min(max(book.rating, 0), 5)
        let pages = "\(Format.number(book.pages)) \(Format.plural(book.pages, pageForms))"
        return Row(
            id: book.id,
            title: book.title,
            author: book.author,
            genre: book.genre,
            initial: book.title.first.map { String($0).uppercased() } ?? "",
            stars: String(repeating: "★", count: rating) + String(repeating: "☆", count: 5 - rating),
            details: ["\(Format.number(book.pages)) стр.", book.genre.rawValue, Format.dayMonthShort(book.finishedAt)],
            xp: "+\(book.xp)",
            accessibilityLabel: "\(book.title), \(book.author). Оценка \(rating) из 5. "
                + "\(pages), \(book.genre.rawValue.lowercased()), \(Format.dayMonthLong(book.finishedAt)). "
                + "Плюс \(book.xp) опыта",
            deleteLabel: "Удалить «\(book.title)»"
        )
    }
}
