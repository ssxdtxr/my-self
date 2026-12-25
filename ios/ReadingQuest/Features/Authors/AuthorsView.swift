import SwiftUI

/// «Коллекция авторов»: a card per author that grows rarer with each book (board «3»).
struct AuthorsView: View {
    /// Changes when the active «Авторы» tab is tapped again: scroll back to the top.
    var scrollToTop = 0
    /// Changes when a book was added or removed: load the cards again, keeping them on screen meanwhile.
    var reload = 0
    /// Opens the add-book form (the empty collection's button).
    var onAddBook: () -> Void = {}
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var model: AuthorsModel?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    AuthorsHeader().id(Self.top)
                    switch model?.state ?? .loading {
                    case let .loaded(content) where content.isEmpty:
                        NoticeCard(notice: AuthorsContent.emptyNotice, icon: .authors, onAction: onAddBook)
                        RarityLegend(columns: typeSize.isAccessibilitySize ? 1 : 2)
                    case let .loaded(content):
                        grid {
                            ForEach(Array(content.cards.enumerated()), id: \.element.id) { index, card in
                                AuthorCardView(card: card, index: index)
                            }
                        }
                    case .loading:
                        grid {
                            ForEach(0 ..< 6, id: \.self) { _ in AuthorCardSkeleton() }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Загружаем коллекцию")
                        .accessibilityAddTraits(.updatesFrequently)
                    case let .failed(error):
                        HomeErrorView(
                            content: AuthorsContent.loadError(error),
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
            let model = model ?? AuthorsModel(api: dependencies.api)
            self.model = model
            await model.load()
        }
    }

    /// Two columns; one at accessibility sizes, where a name needs the width.
    private func grid(@ViewBuilder _ content: () -> some View) -> some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        return LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: columns),
            spacing: 12,
            content: content
        )
    }

    private static let top = "authors-top"
}

/// «Коллекция авторов» and how rarity grows.
private struct AuthorsHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Коллекция авторов")
                .font(.display(26, relativeTo: .largeTitle))
                .tracking(-0.5)
                .accessibilityAddTraits(.isHeader)
            Text(AuthorsContent.subtitle)
                .font(.text(13, relativeTo: .subheadline, weight: .medium))
                .foregroundStyle(Color.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 4)
    }
}

/// An author card: initials, name, rarity, books, progress and what is left.
struct AuthorCardView: View {
    let card: AuthorsContent.Card
    let index: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            monogram.modifier(SpringIn(index: index))
            Text(card.name)
                .font(.text(14, relativeTo: .subheadline, weight: .bold))
                .lineLimit(typeSize.isAccessibilitySize ? 6 : 2, reservesSpace: !typeSize.isAccessibilitySize)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Text(card.rarity.uppercased())
                    .font(.text(11, relativeTo: .caption2, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(card.tone.ink)
                Spacer(minLength: 6)
                Text(card.count)
                    .font(.text(12, relativeTo: .caption))
                    .foregroundStyle(Color.muted)
            }
            ProgressBar(fraction: card.progress, color: card.tone.ink)
            Text(card.next)
                .font(.text(11, relativeTo: .caption2))
                .foregroundStyle(Color.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(cornerRadius: 24)
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(card.tone.ink.opacity(card.tone == .common ? 0.35 : 0.8), lineWidth: 1.5)
        }
        .overlay {
            if card.tone.hasFoil { FoilBorder(color: card.tone.ink, cornerRadius: 24) }
        }
        .overlay(alignment: .topTrailing) {
            QuestIconView(icon: card.tone.icon, size: 34)
                .padding(12)
        }
        .shadow(color: card.tone.glow, radius: 14, y: 10)
        .modifier(FlipIn(index: index))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.accessibilityLabel)
    }

    private var monogram: some View {
        // The circle keeps its size, so its letters stop growing (VoiceOver reads the name anyway).
        Text(card.initials)
            .font(.display(18, relativeTo: .headline))
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(.white)
            .frame(width: 56, height: 56)
            .background(Circle().fill(LinearGradient(
                colors: card.tone.gradient, startPoint: .topLeading, endPoint: .bottomTrailing
            )))
            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
            .padding(2)
            .overlay(Circle().strokeBorder(card.tone.ink, lineWidth: 2))
    }
}

/// A thin bar filled to `fraction`.
private struct ProgressBar: View {
    let fraction: Double
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.ink.opacity(0.08))
                Capsule().fill(color).frame(width: geometry.size.width * fraction)
            }
        }
        .frame(height: 5)
    }
}

/// A placeholder card while the collection loads.
private struct AuthorCardSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SkeletonBar(width: 56, height: 56, cornerRadius: 28)
            SkeletonBar(width: 110, height: 13)
            SkeletonBar(width: 80, height: 10)
            SkeletonBar(height: 5)
            SkeletonBar(width: 120, height: 9)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glass(cornerRadius: 24)
    }
}

/// Four dashed «empty» cards: which rarity comes with how many books (board «16»).
private struct RarityLegend: View {
    let columns: Int

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: columns), spacing: 12) {
            ForEach(AuthorsContent.legend, id: \.name) { item in
                VStack(alignment: .leading) {
                    Circle()
                        .fill(Color.ink.opacity(0.05))
                        .frame(width: 56, height: 56)
                    Spacer(minLength: 12)
                    Text(item.name.uppercased())
                        .font(.text(11, relativeTo: .caption2, weight: .bold))
                        .tracking(0.6)
                        .foregroundStyle(item.tone == .common ? Color.muted : item.tone.ink)
                    Text(item.books)
                        .font(.text(12, relativeTo: .caption))
                        .foregroundStyle(Color.muted)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.ink.opacity(0.12), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(item.name): \(item.books)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Уровни редкости карточек")
    }
}
