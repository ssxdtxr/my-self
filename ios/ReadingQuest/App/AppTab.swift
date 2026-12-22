/// Sections of the tab bar, in order.
enum AppTab: CaseIterable, Hashable {
    case home, shelf, authors, awards

    var title: String {
        switch self {
        case .home: "Главная"
        case .shelf: "Полка"
        case .authors: "Авторы"
        case .awards: "Награды"
        }
    }

    var icon: QuestIcon {
        switch self {
        case .home: .quest
        case .shelf: .shelf
        case .authors: .authors
        case .awards: .awards
        }
    }
}
