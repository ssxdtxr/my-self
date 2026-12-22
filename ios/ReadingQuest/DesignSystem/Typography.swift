import SwiftUI

/// Unbounded for headings and Inter for text, both variable fonts bundled with the app.
/// Sizes follow Dynamic Type relative to the given text style.
enum FontFamily {
    static let display = "Unbounded"
    static let text = "Inter"
}

extension Font {
    static func display(_ size: CGFloat, relativeTo style: TextStyle = .title, weight: Weight = .bold) -> Font {
        .custom(FontFamily.display, size: size, relativeTo: style).weight(weight)
    }

    static func text(_ size: CGFloat, relativeTo style: TextStyle = .body, weight: Weight = .regular) -> Font {
        .custom(FontFamily.text, size: size, relativeTo: style).weight(weight)
    }
}
