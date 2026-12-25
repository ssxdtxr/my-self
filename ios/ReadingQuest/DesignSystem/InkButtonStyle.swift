import SwiftUI

/// Dark pill button from the boards.
struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.text(15, relativeTo: .body, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Capsule().fill(Color.ink))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}
