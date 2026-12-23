import SwiftUI

/// The secondary action from the boards: a white pill with a thin ink outline.
struct GhostButtonStyle: ButtonStyle {
    /// Full width (welcome) or as wide as the label (cards).
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.text(15, relativeTo: .body, weight: .semibold))
            .foregroundStyle(Color.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: fullWidth ? 48 : 0)
            .background(Capsule().fill(.white))
            .overlay(Capsule().strokeBorder(Color.ink.opacity(0.14)))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
