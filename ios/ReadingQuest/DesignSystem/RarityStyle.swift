import SwiftUI

/// Colours of an author card's rarity (boards «3» and «16»).
extension RarityTone {
    /// The clay gem in the card's corner.
    var icon: QuestIcon {
        switch self {
        case .common: .rarityCommon
        case .rare: .rarityRare
        case .epic: .rarityEpic
        case .legendary: .rarityLegendary
        }
    }

    /// A light runs round the border of rare cards and up.
    var hasFoil: Bool { self != .common }

    /// The ring, the rarity line and the progress bar.
    var ink: Color {
        switch self {
        case .common: Color(hex: 0x8E88A3)
        case .rare: Color(hex: 0x1F78C8)
        case .epic: Color(hex: 0x7A3FE0)
        case .legendary: Color(hex: 0xB5650B)
        }
    }

    /// The monogram circle.
    var gradient: [Color] {
        switch self {
        case .common: [Color(hex: 0xB9B3CC), Color(hex: 0x8E88A3)]
        case .rare: [Color(hex: 0x2D7FC9), Color(hex: 0x173E7A)]
        case .epic: [Color(hex: 0x7B4BD9), Color(hex: 0x3A1F7A)]
        case .legendary: [Color(hex: 0xFFC861), Color(hex: 0xC46A0E)]
        }
    }

    /// The card's coloured shadow; none for a common card.
    var glow: Color {
        switch self {
        case .common: .clear
        case .rare: Color(red: 60 / 255, green: 150 / 255, blue: 1, opacity: 0.18)
        case .epic: Color(red: 140 / 255, green: 80 / 255, blue: 1, opacity: 0.22)
        case .legendary: Color(red: 1, green: 170 / 255, blue: 60 / 255, opacity: 0.26)
        }
    }
}
