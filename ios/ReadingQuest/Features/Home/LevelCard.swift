import SwiftUI

/// Level, title, total XP and the bar to the next level, read by VoiceOver as one phrase.
struct LevelCard: View {
    let level: HomeContent.Level
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if typeSize.isAccessibilitySize {
                // Large text: the total XP moves under the title so nothing is squeezed.
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 14) {
                        LevelBadge(level: level.number, size: 58)
                        titleBlock
                    }
                    totalBlock(alignment: .leading)
                }
            } else {
                HStack(spacing: 14) {
                    LevelBadge(level: level.number, size: 58)
                    titleBlock
                    Spacer(minLength: 8)
                    totalBlock(alignment: .trailing).fixedSize()
                }
            }
            HStack(spacing: 10) {
                XPBar(fraction: level.fraction)
                Text("\(level.nextLevel)")
                    .font(.display(13, relativeTo: .footnote))
                    .foregroundStyle(Color.violet)
                    .frame(width: 32, height: 32)
                    .background(RoundedRectangle(cornerRadius: 11).fill(Color.violet.opacity(0.06)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11)
                            .strokeBorder(Color.violet.opacity(0.45), style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                    )
            }
            .padding(.top, 16)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { progressLine; Spacer(minLength: 8); remainingLine }
                VStack(alignment: .leading, spacing: 4) { progressLine; remainingLine }
            }
            .font(.text(13, relativeTo: .footnote))
            .padding(.top, 10)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .padding(.bottom, 16)
        .glass(cornerRadius: 30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(level.accessibilityLabel)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(level.caption.uppercased())
                .font(.text(12, relativeTo: .caption, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Color.muted)
            // One line, slightly smaller if needed: a title must never break inside a word.
            Text(level.title)
                .font(.display(22, relativeTo: .title2))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    private func totalBlock(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            CountingText(text: level.totalXP)
                .font(.display(16, relativeTo: .headline))
                .foregroundStyle(Color.amberInk)
                .lineLimit(1)
            Text("XP всего")
                .font(.text(11, relativeTo: .caption2, weight: .semibold))
                .foregroundStyle(Color.muted)
        }
    }

    private var progressLine: some View {
        HStack(spacing: 6) {
            QuestIconView(icon: .xp, size: 18)
            Text(level.progress).fontWeight(.bold)
        }
    }

    private var remainingLine: some View {
        Text(level.remaining).foregroundStyle(Color.muted)
    }
}

/// The level shield with its number drawn on top.
struct LevelBadge: View {
    let level: Int
    var size: CGFloat = 58

    var body: some View {
        QuestIconView(icon: .levelShield, size: size)
            .overlay(alignment: .topLeading) {
                let fontSize = size * 8 / 24
                ZStack {
                    number.foregroundStyle(Color(hex: 0x4A2FC4)).offset(y: size * 0.6 / 24)
                    number.foregroundStyle(.white)
                }
                .font(.custom(FontFamily.text, fixedSize: fontSize).weight(.heavy))
                .frame(width: size * 0.6)
                .position(x: size * 13.6 / 24, y: size * 15 / 24 - fontSize * 0.36)
            }
            .accessibilityHidden(true)
    }

    private var number: some View {
        Text("\(level)").lineLimit(1).minimumScaleFactor(0.5)
    }
}

/// The XP bar cut into ten "pages" with a warm gradient fill.
private struct XPBar: View {
    let fraction: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var filled = false

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Color.ink.opacity(0.07)
                LinearGradient(colors: [Color(hex: 0xFFC861), .pink], startPoint: .leading, endPoint: .trailing)
                    .frame(width: proxy.size.width * (filled || reduceMotion ? fraction : 0))
                    .shadow(color: Color(hex: 0xFF8C78, opacity: 0.45), radius: 5)
            }
            .mask {
                HStack(spacing: 2) {
                    ForEach(0 ..< 10, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 3)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .frame(height: 16)
        .onAppear {
            guard !filled else { return }
            withAnimation(.timingCurve(0.3, 0.8, 0.3, 1, duration: CountUp.duration).delay(0.15)) { filled = true }
        }
        // A new book moves the bar from where it was.
        .animation(reduceMotion ? nil : .timingCurve(0.3, 0.8, 0.3, 1, duration: CountUp.duration), value: fraction)
    }
}
