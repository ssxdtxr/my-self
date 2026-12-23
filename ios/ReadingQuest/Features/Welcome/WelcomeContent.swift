/// Texts of the welcome screen (board «5 · Приветствие»).
enum WelcomeContent {
    struct Step: Equatable, Identifiable {
        var id: String { title }
        var icon: QuestIcon
        var title: String
        var text: String
        var accessibilityLabel: String { "\(title). \(text)" }
    }

    static let title = "Книжный квест"
    static let subtitle = "Записывай прочитанные книги и прокачивай себя как читателя."
    static let steps = [
        Step(icon: .quest, title: "Добавляй прочитанное", text: "За каждую книгу — опыт и новый уровень."),
        Step(icon: .newAuthor, title: "Собирай авторов", text: "Каждая книга автора повышает редкость его карточки."),
        Step(icon: .flame, title: "Держи серию", text: "Книга каждую неделю, квесты и достижения."),
    ]
    static let addFirstBook = "Добавить первую книгу"
    static let seeExample = "Посмотреть на примере"
}
