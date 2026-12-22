import SwiftUI

/// Frosted glass card from the boards: translucent white over a blur, a bright rim and a soft violet shadow.
struct Glass<S: InsettableShape>: ViewModifier {
    var shape: S
    var tint = Color.white.opacity(0.72)

    func body(content: Content) -> some View {
        content
            .background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay(shape.fill(tint))
                    .overlay(shape.strokeBorder(Color.white.opacity(0.9), lineWidth: 1))
                    .shadow(color: Color(hex: 0x3C2882, opacity: 0.08), radius: 15, y: 10)
            }
    }
}

extension View {
    func glass(cornerRadius: CGFloat, tint: Color = .white.opacity(0.72)) -> some View {
        modifier(Glass(shape: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), tint: tint))
    }

    func glass(_ shape: some InsettableShape, tint: Color = .white.opacity(0.72)) -> some View {
        modifier(Glass(shape: shape, tint: tint))
    }
}
