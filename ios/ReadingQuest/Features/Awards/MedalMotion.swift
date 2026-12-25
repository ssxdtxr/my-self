import SwiftUI

/// How medals move (board «4»): a coin flip in, and on locked ones a glint and a swing at the end of every 3,4 s.
enum MedalMotion {
    static let period: TimeInterval = 3.4
    /// The glint and swing take the last quarter of the period.
    static let activeFrom = 0.75

    /// When a locked medal's first period starts: 1 s, then 0,25 s more per card.
    static func offset(index: Int) -> TimeInterval {
        1 + Double(min(index, 12)) * 0.25
    }

    /// The coin flip after the card's cascade.
    static func badgeDelay(index: Int) -> TimeInterval {
        0.3 + Double(min(index, 12)) * 0.05
    }

    /// 0–1 through the active part of the period, nil while the medal is still.
    static func phase(time: TimeInterval, index: Int) -> Double? {
        let elapsed = time - offset(index: index)
        guard elapsed >= 0 else { return nil }
        let fraction = elapsed.truncatingRemainder(dividingBy: period) / period
        guard fraction >= activeFrom else { return nil }
        return (fraction - activeFrom) / (1 - activeFrom)
    }

    /// The swing in degrees: 0 until 80 %, 14° at 86 %, −9° at 92 %, back to 0 (board's keyframes).
    static func swing(phase: Double) -> Double {
        let points: [(Double, Double)] = [(0.8, 0), (0.86, 14), (0.92, -9), (1, 0)]
        let fraction = activeFrom + phase * (1 - activeFrom)
        guard fraction > points[0].0 else { return 0 }
        for (start, end) in zip(points, points.dropFirst()) where fraction <= end.0 {
            let local = (fraction - start.0) / (end.0 - start.0)
            return start.1 + (end.1 - start.1) * local
        }
        return 0
    }
}

/// The medal spins in like a coin; with Reduce Motion it is simply there.
struct CoinIn: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(shown || reduceMotion ? 0 : 540), axis: (x: 0, y: 1, z: 0))
            .scaleEffect(shown || reduceMotion ? 1 : 0.3)
            .onAppear {
                guard !shown, !reduceMotion else { return shown = true }
                withAnimation(
                    .spring(response: 0.9, dampingFraction: 0.7)
                        .delay(MedalMotion.badgeDelay(index: index))
                ) {
                    shown = true
                }
            }
    }
}

/// A locked medal swings on its ribbon and a glint crosses it now and then; still with Reduce Motion.
struct LockedMedalMotion: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            TimelineView(.animation) { context in
                let phase = MedalMotion.phase(time: context.date.timeIntervalSince(start), index: index)
                content
                    .rotationEffect(.degrees(phase.map(MedalMotion.swing) ?? 0), anchor: .top)
                    .overlay {
                        if let phase {
                            Glint(phase: phase).clipShape(Circle())
                        }
                    }
            }
        }
    }
}

/// A slanted band of light crossing the circle from left to right.
private struct Glint: View {
    let phase: Double

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0), location: 0.42),
                    .init(color: .white.opacity(0.9), location: 0.5),
                    .init(color: .white.opacity(0), location: 0.58),
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .frame(width: width * 1.6, height: width * 1.6)
            .offset(x: width * (-0.3 - 0.7 + 1.4 * phase), y: -width * 0.3)
        }
        .allowsHitTesting(false)
    }
}
