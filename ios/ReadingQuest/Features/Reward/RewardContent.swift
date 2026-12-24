import Foundation

/// What the reward card says after a book was saved (board «8 · Награда и новый уровень»).
struct RewardContent: Equatable, Identifiable {
    enum Confetti: Equatable {
        case normal, dense

        var pieces: Int {
            switch self {
            case .normal: 36
            case .dense: 84
            }
        }
    }

    /// Each card is new, so the same reward twice still shows (and buzzes) again.
    let id = UUID()
    var xp: String
    /// The first line is the headline: the new level, else the first achievement or the new author.
    var lines: [String]
    var accessibilityLabel: String
    var confetti: Confetti

    /// How long the card stays before it leaves by itself.
    static let duration: TimeInterval = 4

    init(_ reward: Reward) {
        xp = "+\(reward.xp)"
        var lines: [String] = []
        if let level = reward.levelUp {
            lines.append("Уровень \(level.level) — \(level.title)!")
        }
        lines += reward.unlocked.map { "Достижение: \($0)" }
        if reward.newAuthor {
            lines.append("Новый автор в коллекции")
        }
        if lines.isEmpty {
            lines = ["Книга на полке"]
        }
        self.lines = lines
        // «Плюс 296 XP. Уровень 6 — Мудрец! Достижение: …»: a line ending in «!» needs no full stop after it.
        accessibilityLabel = (["Плюс \(reward.xp) XP"] + lines).enumerated().reduce(into: "") { text, item in
            guard item.offset > 0 else { return text = item.element }
            text += text.hasSuffix("!") ? " " : ". "
            text += item.element
        }
        confetti = reward.levelUp == nil ? .normal : .dense
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.xp == rhs.xp && lhs.lines == rhs.lines && lhs.confetti == rhs.confetti
    }
}
