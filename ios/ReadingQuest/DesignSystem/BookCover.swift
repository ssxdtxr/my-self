import SwiftUI

/// A generated cover: the genre's colour and the title's first letter. Decorative.
struct BookCover: View {
    let genre: Genre
    let initial: String
    /// 42×58 on the home, 54×76 on the shelf.
    var size = CGSize(width: 42, height: 58)

    var body: some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(LinearGradient(colors: Self.colors(genre), startPoint: .top, endPoint: .bottomTrailing))
            .overlay(alignment: .leading) {
                Rectangle().fill(Color.black.opacity(0.25)).frame(width: 3)
            }
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay {
                Text(initial)
                    .font(.display(size.width * 0.38, relativeTo: .headline))
                    .foregroundStyle(.white)
            }
            .frame(width: size.width, height: size.height)
            .accessibilityHidden(true)
    }

    static func colors(_ genre: Genre) -> [Color] {
        switch genre {
        case .fiction: [Color(hex: 0x6D5BFF), Color(hex: 0x1FA89C)]
        case .classics: [Color(hex: 0xE2703F), Color(hex: 0xA8285C)]
        case .novel: [Color(hex: 0xD99A1E), Color(hex: 0xB4472A)]
        case .detective: [Color(hex: 0x4A5A8F), Color(hex: 0x1B1433)]
        case .nonFiction: [Color(hex: 0x22B585), Color(hex: 0x1C7C9C)]
        case .poetry: [Color(hex: 0xFF6B8B), Color(hex: 0x7C5CFF)]
        }
    }
}
