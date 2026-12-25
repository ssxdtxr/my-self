import SwiftUI

/// «Достижения»: all nine medals, open and still to earn (board «4»).
struct AwardsView: View {
    /// Changes when the active «Награды» tab is tapped again: scroll back to the top.
    var scrollToTop = 0
    /// Changes when a book was added or removed: load the medals again, keeping them on screen meanwhile.
    var reload = 0
    /// Opens the add-book form (the «no medals» button).
    var onAddBook: () -> Void = {}
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var model: AwardsModel?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    AwardsHeader(subtitle: subtitle).id(Self.top)
                    switch model?.state ?? .loading {
                    case let .loaded(content):
                        if content.noneOpened {
                            NoticeCard(notice: AwardsContent.emptyNotice, icon: .awards, onAction: onAddBook)
                        }
                        grid {
                            ForEach(Array(content.medals.enumerated()), id: \.element.id) { index, medal in
                                MedalCard(
                                    medal: medal, index: index, closest: medal.id == content.closest,
                                    accessibilityLabel: content.accessibilityLabel(for: medal)
                                )
                                .cascade(min(index, 6))
                            }
                        }
                    case .loading:
                        grid {
                            ForEach(0 ..< 6, id: \.self) { _ in MedalCardSkeleton() }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Загружаем достижения")
                        .accessibilityAddTraits(.updatesFrequently)
                    case let .failed(error):
                        HomeErrorView(
                            content: AwardsContent.loadError(error),
                            isRetrying: model?.isRetrying ?? false,
                            onRetry: { Task { await model?.retry() } }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .onChange(of: scrollToTop) {
                withAnimation(.snappy) { proxy.scrollTo(Self.top, anchor: .top) }
            }
            .onChange(of: reload) {
                Task { await model?.refresh() }
            }
        }
        .task {
            let model = model ?? AwardsModel(api: dependencies.api)
            self.model = model
            await model.load()
        }
    }

    /// Two columns; one at accessibility sizes.
    private func grid(@ViewBuilder _ content: () -> some View) -> some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        return LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: columns),
            spacing: 12,
            content: content
        )
    }

    /// «Открыто 6 из 9», or the promise of the first medal.
    @MainActor private var subtitle: String? {
        guard let content = model?.content else { return nil }
        return content.noneOpened ? AwardsContent.emptySubtitle : content.opened
    }

    private static let top = "awards-top"
}

/// «Достижения» and «Открыто 6 из 9».
private struct AwardsHeader: View {
    let subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Достижения")
                .font(.display(26, relativeTo: .largeTitle))
                .tracking(-0.5)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.text(14, relativeTo: .subheadline))
                    .foregroundStyle(Color.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 4)
    }
}

/// A medal: the clay emblem in a circle, name, what it takes and «Получено» or «9 / 10».
struct MedalCard: View {
    let medal: AwardsContent.Medal
    let index: Int
    var closest = false
    var accessibilityLabel: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 8) {
            if closest {
                Text("Ближе всего")
                    .font(.text(11, relativeTo: .caption2, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.violet))
            }
            MedalBadge(medal: medal, index: index)
            Group {
                Text(medal.name)
                    .font(.text(14, relativeTo: .subheadline, weight: .bold))
                Text(medal.description)
                    .font(.text(12, relativeTo: .caption))
                    .foregroundStyle(Color.muted)
                    .lineLimit(typeSize.isAccessibilitySize ? 6 : 2, reservesSpace: !typeSize.isAccessibilitySize)
                Text(medal.progress)
                    .font(.text(12, relativeTo: .caption, weight: .bold))
                    .foregroundStyle(Color.amberInk)
                    .monospacedDigit()
            }
            .multilineTextAlignment(.center)
            .opacity(medal.unlocked ? 1 : 0.6)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .glass(cornerRadius: 24)
        .overlay {
            if closest {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.violet.opacity(0.35), lineWidth: 2)
            }
        }
        .shadow(color: closest ? Color.violet.opacity(0.18) : .clear, radius: 14, y: 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel ?? medal.accessibilityLabel)
    }
}

/// The emblem: warm and glowing when open, grey when still to earn.
struct MedalBadge: View {
    let medal: AwardsContent.Medal
    let index: Int

    var body: some View {
        QuestIconView(icon: medal.icon, size: 60)
            .grayscale(medal.unlocked ? 0 : 1)
            .frame(width: 64, height: 64)
            .background(
                Circle()
                    .fill(LinearGradient(
                        colors: medal.unlocked
                            ? [Color(hex: 0xFFC861), Color(hex: 0xFF6B8B)]
                            : [Color(hex: 0xCFCADC), Color(hex: 0xA9A3BD)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .overlay(alignment: .top) {
                        // The inner light on the top edge, as on the board.
                        Circle().trim(from: 0.55, to: 0.95).stroke(.white.opacity(0.45), lineWidth: 2)
                    }
                    .shadow(
                        color: medal.unlocked ? Color(red: 1, green: 140 / 255, blue: 100 / 255, opacity: 0.4) : .clear,
                        radius: 11,
                        y: 8
                    )
            )
            .opacity(medal.unlocked ? 1 : 0.6)
            .modifier(LockedMotionIfNeeded(locked: !medal.unlocked, index: index))
            .modifier(CoinIn(index: index))
    }
}

/// Only locked medals swing and glint.
private struct LockedMotionIfNeeded: ViewModifier {
    let locked: Bool
    let index: Int

    func body(content: Content) -> some View {
        if locked {
            content.modifier(LockedMedalMotion(index: index))
        } else {
            content
        }
    }
}

/// A placeholder medal card while the medals load.
private struct MedalCardSkeleton: View {
    var body: some View {
        VStack(spacing: 10) {
            SkeletonBar(width: 64, height: 64, cornerRadius: 32)
            SkeletonBar(width: 100, height: 13)
            SkeletonBar(width: 120, height: 10)
            SkeletonBar(width: 50, height: 10)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .glass(cornerRadius: 24)
    }
}
