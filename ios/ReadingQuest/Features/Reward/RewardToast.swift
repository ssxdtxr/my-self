import SwiftUI

/// The reward card at the top of the screen with confetti (board «8»). It leaves by itself or on a tap.
struct RewardToast: View {
    let content: RewardContent
    var onDismiss: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        HStack(spacing: 14) {
            Text(content.xp)
                .font(.display(22, relativeTo: .title2))
                .foregroundStyle(Color(hex: 0xFFE0A3))
                .fixedSize()
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Array(content.lines.enumerated()), id: \.offset) { index, line in
                    Text(line)
                        .font(
                            index == 0
                                ? .text(14, relativeTo: .subheadline, weight: .bold)
                                : .text(12, relativeTo: .footnote)
                        )
                        .foregroundStyle(index == 0 ? .white : .white.opacity(0.88))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(minHeight: 76)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(hex: 0x2C1E5A, opacity: 0.94), Color(hex: 0x782C60, opacity: 0.92)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .shadow(color: Color(hex: 0x2C1E5A, opacity: 0.35), radius: 18, y: 10)
        )
        .overlay(alignment: .top) {
            if !reduceMotion {
                ConfettiBurst(pieces: content.confetti.pieces)
                    .frame(width: 0, height: 0)
                    .allowsHitTesting(false)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onDismiss)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(content.accessibilityLabel)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Закрыть")
        .accessibilityAction(.default, onDismiss)
        .sensoryFeedback(.success, trigger: content.id)
        .onAppear {
            AccessibilityNotification.Announcement(content.accessibilityLabel).post()
        }
        .task(id: content.id) {
            try? await Task.sleep(for: .seconds(RewardContent.duration))
            if !Task.isCancelled { onDismiss() }
        }
    }
}

/// Paper bits and stars bursting from a point and falling (Canvas, once).
private struct ConfettiBurst: View {
    let pieces: Int
    @State private var start = Date()

    private static let colors: [Color] = [
        Color(hex: 0xFFC861), .pink, Color(hex: 0xB9A6FF), Color(hex: 0x7C5CFF), Color(hex: 0x9EE6DA), .white,
    ]

    var body: some View {
        TimelineView(.animation) { context in
            let time = context.date.timeIntervalSince(start)
            Canvas { canvas, _ in
                for index in 0 ..< pieces {
                    draw(index, time: time, in: &canvas)
                }
            }
            .frame(width: 420, height: 640)
            .offset(y: 280)
        }
        .accessibilityHidden(true)
    }

    private func draw(_ index: Int, time: TimeInterval, in canvas: inout GraphicsContext) {
        // A fixed pseudo-random spread per piece, so every frame agrees.
        let seed = Double(index) * 12.9898
        let random = { (salt: Double) in (sin(seed + salt) * 43758.5453).truncatingRemainder(dividingBy: 1).magnitude }
        let life = 1.4 + random(1) * 0.8
        guard time < life else { return }
        let angle = (-0.5 - random(2)) * Double.pi // upward, spread to both sides
        let speed = 260 + random(3) * 260
        let gravity = 620.0
        let x = 210 + cos(angle) * speed * time
        let y = 40 + sin(angle) * speed * time + gravity * time * time / 2
        let fade = max(0, 1 - time / life)
        var piece = canvas
        piece.opacity = fade
        piece.translateBy(x: x, y: y)
        piece.rotate(by: .radians(time * (4 + random(4) * 8) * (index.isMultiple(of: 2) ? 1 : -1)))
        let color = Self.colors[index % Self.colors.count]
        let size = 6 + random(5) * 6
        piece.fill(Path(CGRect(x: -size / 2, y: -size / 4, width: size, height: size / 2)), with: .color(color))
    }
}
