import SwiftUI

/// Design tokens from the canvas boards (`src/app/styles/global.css`).
extension Color {
    static let ink = Color(hex: 0x1B1433)
    static let muted = Color(hex: 0x625C78)
    static let violet = Color(hex: 0x7C5CFF)
    static let violetDeep = Color(hex: 0x5B3DE0)
    static let pink = Color(hex: 0xFF6B8B)
    static let coral = Color(hex: 0xFF9A6E)
    static let mint = Color(hex: 0x22B585)
    static let gold = Color(hex: 0xF5A524)
    static let amberInk = Color(hex: 0xB5650B)
    static let danger = Color(hex: 0xE5486F)

    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
