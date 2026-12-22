import SwiftUI

/// White background with soft violet, coral and mint blurred orbs, as on the boards. Decorative.
struct OrbBackground: View {
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack {
                Color.white
                orb(.violet, opacity: 0.30, size: width * 0.95)
                    .position(x: width * 0.05, y: proxy.size.height * 0.08)
                orb(.coral, opacity: 0.26, size: width * 0.8)
                    .position(x: width * 1.0, y: proxy.size.height * 0.30)
                orb(.mint, opacity: 0.22, size: width * 0.9)
                    .position(x: width * 0.15, y: proxy.size.height * 0.78)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func orb(_ color: Color, opacity: Double, size: CGFloat) -> some View {
        Circle()
            .fill(color.opacity(opacity))
            .frame(width: size, height: size)
            .blur(radius: size * 0.32)
    }
}
