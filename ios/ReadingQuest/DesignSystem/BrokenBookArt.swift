import SwiftUI

/// The «broken book» illustration of the error boards: a cracked book with a torn page and loose letters.
/// Decorative; floats gently unless Reduce Motion is on.
struct BrokenBookArt: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 160, size.height / 110)
            context.scaleBy(x: scale, y: scale)
            let ink = GraphicsContext.Shading.color(.ink)
            let line = StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)

            context.fill(
                Path(ellipseIn: CGRect(x: 34, y: 94, width: 92, height: 12)),
                with: .color(Color.violet.opacity(0.12))
            )
            let book = Path(roundedRect: CGRect(x: 48, y: 16, width: 64, height: 76), cornerRadius: 8)
            context.fill(book, with: .color(Color(hex: 0xF4F0FF)))
            context.stroke(book, with: ink, style: line)
            context.stroke(Self.polyline([(58, 16), (58, 92)]), with: ink, style: line)

            var tear = Self.polyline([(100, 30), (124, 30), (119, 38), (125, 45), (118, 51), (123, 60), (100, 60)])
            tear.closeSubpath()
            context.fill(tear, with: .color(.white))
            context.stroke(tear, with: ink, style: line)
            context.stroke(
                Self.polyline([(104, 40), (114, 40)]).union(Self.polyline([(104, 48), (112, 48)])),
                with: .color(Color.violet.opacity(0.35)),
                style: line
            )
            context.stroke(
                Self.polyline([(80, 26), (74, 40), (83, 46), (75, 60), (82, 68), (77, 82)]),
                with: .color(Color(hex: 0xF2577F)),
                style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
            )
            for (letter, x, y, size, color) in [
                ("А", 30.0, 92.0, 14.0, Color.violet), ("Я", 122, 96, 12, .pink),
                ("Ж", 40, 70, 10, Color(hex: 0xFFC861)),
            ] {
                context.draw(
                    Text(letter).font(.custom(FontFamily.display, size: size).weight(.bold)).foregroundColor(color),
                    at: CGPoint(x: x, y: y),
                    anchor: .bottomLeading
                )
            }
        }
        .aspectRatio(160 / 110, contentMode: .fit)
        .offset(y: floating ? -4 : 0)
        .animation(reduceMotion ? nil : .easeInOut(duration: 2.4).repeatForever(), value: floating)
        .onAppear { floating = true }
        .accessibilityHidden(true)
    }

    private static func polyline(_ points: [(CGFloat, CGFloat)]) -> Path {
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        return path
    }
}
