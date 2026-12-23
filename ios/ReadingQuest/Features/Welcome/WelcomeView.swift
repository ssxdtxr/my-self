import SwiftUI

/// First launch: what the game is about and the first step (board «5 · Приветствие»).
struct WelcomeView: View {
    var onAddFirstBook: () -> Void
    var onSeeExample: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                QuestIconView(icon: .pages, size: 28)
                    .frame(width: 60, height: 60)
                    .glass(cornerRadius: 20, tint: .white.opacity(0.8))
                    .scaleEffect(appeared || reduceMotion ? 1 : 0.01)
                    .rotationEffect(.degrees(appeared || reduceMotion ? 0 : -200))
                    .animation(.spring(response: 0.7, dampingFraction: 0.62), value: appeared)
                    .accessibilityHidden(true)
                TumblingTitle(text: WelcomeContent.title, appeared: appeared || reduceMotion)
                    .padding(.top, 10)
                Text(WelcomeContent.subtitle)
                    .font(.text(16, relativeTo: .body))
                    .foregroundStyle(Color.muted)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 12) {
                    ForEach(Array(WelcomeContent.steps.enumerated()), id: \.element.id) { index, step in
                        StepCard(step: step)
                            .opacity(appeared || reduceMotion ? 1 : 0)
                            .rotation3DEffect(
                                .degrees(appeared || reduceMotion ? 0 : -60),
                                axis: (x: 0, y: 1, z: 0),
                                anchor: .leading,
                                perspective: 0.6
                            )
                            .animation(
                                .spring(response: 0.75, dampingFraction: 0.7).delay(0.9 + Double(index) * 0.15),
                                value: appeared
                            )
                    }
                }
                .padding(.top, 10)
            }
            .padding(.horizontal, 18)
            .padding(.top, 40)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 10) {
                Button(WelcomeContent.addFirstBook, action: onAddFirstBook)
                    .buttonStyle(CTAButtonStyle())
                Button(WelcomeContent.seeExample, action: onSeeExample)
                    .buttonStyle(GhostButtonStyle(fullWidth: true))
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { OrbBackground() }
        .onAppear { appeared = true }
    }
}

/// One of the three things the game is about: icon in a white circle, title and a line of text.
private struct StepCard: View {
    let step: WelcomeContent.Step

    var body: some View {
        HStack(spacing: 14) {
            QuestIconView(icon: step.icon, size: 26)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.78)))
                .overlay(Circle().strokeBorder(Color.ink.opacity(0.06)))
                .shadow(color: Color(hex: 0x3C2882, opacity: 0.08), radius: 6, y: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(step.title)
                    .font(.text(14, relativeTo: .subheadline, weight: .semibold))
                Text(step.text)
                    .font(.text(13, relativeTo: .footnote))
                    .foregroundStyle(Color.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .glass(cornerRadius: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(step.accessibilityLabel)
    }
}

/// The heading whose letters tumble into place one after another; words wrap whole at large text.
private struct TumblingTitle: View {
    let text: String
    let appeared: Bool

    var body: some View {
        let words = text.split(separator: " ").map(String.init)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { letters(words) }
            VStack(alignment: .leading, spacing: 0) { letters(words) }
        }
        .font(.display(34, relativeTo: .largeTitle))
        .kerning(-1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private func letters(_ words: [String]) -> some View {
        let offsets = words.indices.map { words[..<$0].reduce(0) { $0 + $1.count } }
        ForEach(Array(words.enumerated()), id: \.offset) { wordIndex, word in
            HStack(spacing: 0) {
                ForEach(Array(word.enumerated()), id: \.offset) { index, letter in
                    Letter(character: String(letter), index: offsets[wordIndex] + index, appeared: appeared)
                }
            }
            .fixedSize()
        }
    }
}

private struct Letter: View {
    let character: String
    let index: Int
    let appeared: Bool

    var body: some View {
        Text(character)
            .opacity(appeared ? 1 : 0)
            .scaleEffect(appeared ? 1 : 0.6, anchor: .bottom)
            .rotation3DEffect(.degrees(appeared ? 0 : 95), axis: (x: 1, y: 0, z: 0), anchor: .bottom)
            .rotationEffect(.degrees(appeared ? 0 : -12))
            .offset(y: appeared ? 0 : 30)
            .animation(
                .spring(response: 0.6, dampingFraction: 0.55).delay(0.2 + Double(index) * 0.038),
                value: appeared
            )
    }
}
