import SwiftUI

/// How author cards come in (board «3»): a flip, one card after another, the monogram springing in after.
enum AuthorCardMotion {
    static let step: TimeInterval = 0.055
    /// One full run of the light round a rare card's border.
    static let foilTurn: TimeInterval = 3.2

    static func delay(index: Int) -> TimeInterval {
        Double(min(index, 12)) * step
    }

    static func monogramDelay(index: Int) -> TimeInterval {
        delay(index: index) + 0.45
    }
}

/// The card flips in from behind; with Reduce Motion it only fades in.
struct FlipIn: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .rotation3DEffect(.degrees(shown || reduceMotion ? 0 : -180), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .scaleEffect(shown || reduceMotion ? 1 : 0.8)
            .onAppear {
                guard !shown else { return }
                let animation: Animation = reduceMotion
                    ? .easeOut(duration: 0.25)
                    : .spring(response: 0.7, dampingFraction: 0.78).delay(AuthorCardMotion.delay(index: index))
                withAnimation(animation) { shown = true }
            }
    }
}

/// The monogram pops in on a spring after its card.
struct SpringIn: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : 0.3)
            .onAppear {
                guard !shown, !reduceMotion else { return shown = true }
                withAnimation(
                    .spring(response: 0.5, dampingFraction: 0.5)
                        .delay(AuthorCardMotion.monogramDelay(index: index))
                ) {
                    shown = true
                }
            }
    }
}

/// A light running round the border of a rare card; a still border with Reduce Motion.
struct FoilBorder: View {
    let color: Color
    let cornerRadius: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate / AuthorCardMotion.foilTurn
            let angle = reduceMotion ? 0 : turn.truncatingRemainder(dividingBy: 1) * 360
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    AngularGradient(
                        stops: [
                            .init(color: color.opacity(0), location: 0),
                            .init(color: color, location: 60 / 360),
                            .init(color: .white, location: 90 / 360),
                            .init(color: color, location: 120 / 360),
                            .init(color: color.opacity(0), location: 200 / 360),
                            .init(color: color.opacity(0), location: 1),
                        ],
                        center: .center,
                        angle: .degrees(angle)
                    ),
                    lineWidth: 2
                )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
