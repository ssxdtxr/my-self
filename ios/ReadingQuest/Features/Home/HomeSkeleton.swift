import SwiftUI

/// Placeholders of the home cards while data loads (boards «Загрузка · Главная», «12 · Загрузка примера»).
/// VoiceOver hears one phrase instead of the bars.
struct HomeSkeleton: View {
    /// What is loading, read by VoiceOver: «Загружаем прогресс» or «Загружаем пример полки».
    let accessibilityLabel: String
    /// A visible line in the level card, e.g. «Загружаем пример…».
    var message: String?
    /// Placeholder header (the example's board); the home loading shows the real header above instead.
    var showsHeader = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dot = 0

    var body: some View {
        VStack(spacing: 14) {
            if showsHeader { header }
            cards
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 8) {
                SkeletonBar(width: 120, height: 12)
                SkeletonBar(width: 210, height: 26)
            }
            Spacer()
            SkeletonBar(width: 52, height: 52, cornerRadius: 26)
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 4)
    }

    @ViewBuilder private var cards: some View {
        VStack(alignment: .leading, spacing: 10) {
            SkeletonBar(width: 70, height: 10)
            SkeletonBar(width: 170, height: 22)
            SkeletonBar(height: 12).padding(.top, 8)
            SkeletonBar(width: 200, height: 10)
            if let message {
                HStack(spacing: 6) {
                    BouncingDots(active: !reduceMotion)
                    Text(message)
                }
                .font(.text(13, relativeTo: .footnote, weight: .semibold))
                .foregroundStyle(Color.violet)
                .padding(.top, 6)
            }
        }
        .padding(20)
        .glass(cornerRadius: 30)

        HStack(spacing: 10) {
            ForEach(0 ..< 3, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 10) {
                    SkeletonBar(width: 40, height: 22)
                    SkeletonBar(width: 54, height: 10)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glass(cornerRadius: 20)
            }
        }

        ForEach(0 ..< 4, id: \.self) { _ in
            HStack(spacing: 14) {
                SkeletonBar(width: 42, height: 58, cornerRadius: 8)
                VStack(alignment: .leading, spacing: 8) {
                    SkeletonBar(height: 13).padding(.trailing, 40)
                    SkeletonBar(width: 110, height: 10)
                }
                SkeletonBar(width: 40, height: 22, cornerRadius: 10)
            }
            .padding(12)
            .glass(cornerRadius: 20)
        }
    }
}

/// Three violet dots hopping one after another.
private struct BouncingDots: View {
    let active: Bool
    @State private var raised = false

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0 ..< 3, id: \.self) { index in
                Circle()
                    .fill(Color.violet)
                    .frame(width: 5, height: 5)
                    .offset(y: raised && active ? -3 : 0)
                    .animation(
                        active ? .easeInOut(duration: 0.4).repeatForever().delay(Double(index) * 0.13) : nil,
                        value: raised
                    )
            }
        }
        .onAppear { raised = true }
    }
}
