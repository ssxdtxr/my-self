import SwiftUI

/// The main call to action from the boards: a full-width gold-to-pink pill with ink text.
struct CTAButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.text(16, relativeTo: .body, weight: .bold))
            .foregroundStyle(Color.ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(
                Capsule()
                    .fill(LinearGradient(
                        colors: [Color(hex: 0xFFC861), Color(hex: 0xFF8FA3)],
                        startPoint: .leading, endPoint: .trailing
                    ))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.7), lineWidth: 1).blendMode(.overlay))
                    .shadow(color: Color(hex: 0xFF8C82, opacity: 0.45), radius: 12, y: 8)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
