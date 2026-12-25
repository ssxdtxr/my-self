import Foundation

/// What the awards screen shows (board «4 · Достижения»): all nine medals in the server's order.
struct AwardsContent: Equatable {
    struct Medal: Equatable, Identifiable {
        var id: AchievementID
        var name: String
        var description: String
        var icon: QuestIcon
        var unlocked: Bool
        /// «Получено» or «9 / 10».
        var progress: String
        /// 0–1 of the way to the goal.
        var fraction: Double
        var accessibilityLabel: String
    }

    /// «Открыто 6 из 9»
    var opened: String
    var medals: [Medal]

    /// Nothing unlocked yet (board «17»).
    var noneOpened: Bool { !medals.contains(where: \.unlocked) }

    init(achievements: [Achievement]) {
        medals = achievements.map(Self.medal)
        opened = "Открыто \(medals.filter(\.unlocked).count) из \(medals.count)"
    }

    static func icon(_ id: AchievementID) -> QuestIcon {
        switch id {
        case .first: .medalFirstPage
        case .worm: .medalBookworm
        case .collector: .medalCollector
        case .loyal: .medalLoyal
        case .marathon: .medalMarathon
        case .omnivore: .medalOmnivore
        case .heavy: .medalHeavyweight
        case .streak: .medalStreak
        case .legend: .medalLegend
        }
    }

    private static func medal(_ achievement: Achievement) -> Medal {
        let goal = max(achievement.goal, 1)
        let current = min(max(achievement.current, 0), goal)
        let status = achievement.unlocked
            ? "Получено"
            : "Пока нет: \(Format.number(current)) из \(Format.number(goal))"
        return Medal(
            id: achievement.id,
            name: achievement.name,
            description: achievement.description,
            icon: icon(achievement.id),
            unlocked: achievement.unlocked,
            progress: achievement.unlocked ? "Получено" : "\(Format.number(current)) / \(Format.number(goal))",
            fraction: achievement.unlocked ? 1 : Double(current) / Double(goal),
            accessibilityLabel: "\(achievement.name). \(achievement.description). \(status)"
        )
    }
}
