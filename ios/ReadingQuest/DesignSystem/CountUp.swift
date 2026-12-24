import SwiftUI

/// Counting a number up from 0 when the home appears (board «02 · Главная»).
enum CountUp {
    static let duration: TimeInterval = 1

    /// How far the count is, 0…1, with an ease-out curve; at once 1 with Reduce Motion.
    static func progress(elapsed: TimeInterval, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 1 }
        let linear = min(max(elapsed / duration, 0), 1)
        return 1 - pow(1 - linear, 3)
    }

    /// The text with its number scaled to `progress`, keeping its grouping and a «,d» decimal: «1 758», «3,1k».
    static func text(_ final: String, progress: Double) -> String {
        guard progress < 1 else { return final }
        let chars = Array(final)
        guard let first = chars.firstIndex(where: \.isNumber) else { return final }
        var end = first
        var digits = ""
        var separator: Character?
        var hasDecimal = false
        while end < chars.count {
            let char = chars[end]
            if char.isNumber {
                digits.append(char)
            } else if char == ",", !hasDecimal, end + 1 < chars.count, chars[end + 1].isNumber {
                hasDecimal = true
                digits.append(".")
            } else if char.isWhitespace, !hasDecimal, end + 1 < chars.count, chars[end + 1].isNumber {
                separator = char
            } else {
                break
            }
            end += 1
        }
        guard let value = Double(digits) else { return final }
        let scale = hasDecimal ? 10.0 : 1.0
        let scaled = Int((value * scale * max(progress, 0)).rounded(.toNearestOrAwayFromZero))
        let number: String = if hasDecimal {
            scaled % 10 == 0 ? "\(scaled / 10)" : "\(scaled / 10),\(scaled % 10)"
        } else if let separator {
            Format.number(scaled).replacingOccurrences(of: Format.nbsp, with: String(separator))
        } else {
            "\(scaled)"
        }
        return String(chars[..<first]) + number + String(chars[end...])
    }
}

/// A text that counts its number up from 0 for a second after it appears. VoiceOver reads the parent's label,
/// which carries the final number.
struct CountingText: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?
    @State private var done = false

    var body: some View {
        TimelineView(.animation(paused: done || reduceMotion)) { context in
            let elapsed = start.map { context.date.timeIntervalSince($0) } ?? 0
            Text(CountUp.text(
                text,
                progress: done ? 1 : CountUp.progress(elapsed: elapsed, reduceMotion: reduceMotion)
            ))
            .monospacedDigit()
        }
        .task {
            guard start == nil else { return }
            start = Date()
            try? await Task.sleep(for: .seconds(CountUp.duration))
            done = true
        }
    }
}

/// Home blocks rise in one after another with a slight tilt; nothing moves with Reduce Motion.
struct Cascade: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        let hidden = !shown && !reduceMotion
        content
            .opacity(hidden ? 0 : 1)
            .offset(y: hidden ? 22 : 0)
            .rotationEffect(.degrees(hidden ? 2 : 0), anchor: .topLeading)
            .onAppear {
                guard !shown else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.75).delay(Double(index) * 0.06)) {
                    shown = true
                }
            }
    }
}

extension View {
    func cascade(_ index: Int) -> some View {
        modifier(Cascade(index: index))
    }
}

/// A springy press for the tab bar and «+».
struct SpringPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.88 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: configuration.isPressed)
    }
}
