import SwiftUI

/// Clay icons exported from `src/shared/ui/quest-icons` (`make icons`). Each has a small set (details hidden)
/// and a large one used from 32 pt, like `is-sm` / `is-lg` on the web.
enum QuestIcon: String, CaseIterable {
    case quest, shelf, authors, awards, plus, close, search, trash, check, flame, xp, level
    case newAuthor = "new-author"
    case star, pages, genre
    /// The level shield without its number: `LevelBadge` draws the number on top.
    case levelShield = "level-shield"
    case starFilled = "star-filled"
    case medalFirstPage = "medal-first-page"
    case medalBookworm = "medal-bookworm"
    case medalCollector = "medal-collector"
    case medalLoyal = "medal-loyal"
    case medalMarathon = "medal-marathon"
    case medalOmnivore = "medal-omnivore"
    case medalHeavyweight = "medal-heavyweight"
    case medalStreak = "medal-streak"
    case medalLegend = "medal-legend"

    static let largeDetailFrom: CGFloat = 32

    func assetName(size: CGFloat) -> String {
        "\(rawValue)-\(size >= Self.largeDetailFrom ? "lg" : "sm")"
    }
}

/// A decorative icon. `muted` "cools" the clay to grey, as an inactive tab on the web.
struct QuestIconView: View {
    let icon: QuestIcon
    var size: CGFloat = 22
    var muted = false

    var body: some View {
        Image(icon.assetName(size: size))
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .grayscale(muted ? 0.85 : 0)
            .opacity(muted ? 0.6 : 1)
            .accessibilityHidden(true)
    }
}
