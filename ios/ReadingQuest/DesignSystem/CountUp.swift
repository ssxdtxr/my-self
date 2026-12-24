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

    /// The text with its number counted from `start` (0 when nil or in other units) to the final value, keeping
    /// the final text's grouping and «,d» decimal: «1 758», «3,1k».
    static func text(_ final: String, from start: String? = nil, progress: Double) -> String {
        guard progress < 1, let target = Number(final) else { return final }
        let origin = start.flatMap(Number.init)
            .flatMap { $0.prefix == target.prefix && $0.suffix == target.suffix ? $0 : nil }
        let value = (origin?.value ?? 0) + (target.value - (origin?.value ?? 0)) * max(progress, 0)
        return target.formatted(value)
    }
}

/// A number inside a text with what surrounds it.
private struct Number {
    var prefix: String
    var value: Double
    var suffix: String
    var separator: Character?
    var hasDecimal: Bool

    init?(_ text: String) {
        let chars = Array(text)
        guard let first = chars.firstIndex(where: \.isNumber) else { return nil }
        var end = first
        var digits = ""
        var separator: Character?
        var hasDecimal = false
        while end < chars.count {
            let char = chars[end]
            let nextIsDigit = end + 1 < chars.count && chars[end + 1].isNumber
            if char.isNumber {
                digits.append(char)
            } else if char == ",", !hasDecimal, nextIsDigit {
                hasDecimal = true
                digits.append(".")
            } else if char.isWhitespace, !hasDecimal, nextIsDigit {
                separator = char
            } else {
                break
            }
            end += 1
        }
        guard let value = Double(digits) else { return nil }
        prefix = String(chars[..<first])
        suffix = String(chars[end...])
        self.value = value
        self.separator = separator
        self.hasDecimal = hasDecimal
    }

    /// `value` written the way this number was written.
    func formatted(_ value: Double) -> String {
        let scale = hasDecimal ? 10.0 : 1.0
        let scaled = Int((value * scale).rounded(.toNearestOrAwayFromZero))
        let number: String = if hasDecimal {
            scaled % 10 == 0 ? "\(scaled / 10)" : "\(scaled / 10),\(scaled % 10)"
        } else if let separator {
            Format.number(scaled).replacingOccurrences(of: Format.nbsp, with: String(separator))
        } else {
            "\(scaled)"
        }
        return prefix + number + suffix
    }
}

/// A text that counts its number up from 0 for a second after it appears. VoiceOver reads the parent's label,
/// which carries the final number.
struct CountingText: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the current count started, and the value it counts from (nil: from 0).
    @State private var start: Date?
    @State private var from: String?
    @State private var done = false

    var body: some View {
        TimelineView(.animation(paused: done || reduceMotion)) { context in
            let elapsed = start.map { context.date.timeIntervalSince($0) } ?? 0
            Text(CountUp.text(
                text,
                from: from,
                progress: done ? 1 : CountUp.progress(elapsed: elapsed, reduceMotion: reduceMotion)
            ))
            .monospacedDigit()
        }
        // A new value (after a book was added) counts on from the old one, not from 0.
        .task(id: text) {
            if start != nil, !done { from = nil } // a change mid-count: no old value to start from
            done = false
            start = Date()
            try? await Task.sleep(for: .seconds(CountUp.duration))
            if !Task.isCancelled { done = true }
        }
        .onChange(of: text) { old, _ in from = old }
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
