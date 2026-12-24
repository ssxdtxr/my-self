import SwiftUI

/// «Моя полка»: every book the reader added, newest first (board «2 · Полка»).
struct ShelfView: View {
    /// Changes when the active «Полка» tab is tapped again: scroll back to the top.
    var scrollToTop = 0
    /// Changes when a book was added or removed: load the shelf again, keeping it on screen meanwhile.
    var reload = 0
    /// Opens the add-book form, with a title from an empty search.
    var onAddBook: (String) -> Void = { _ in }
    @Environment(\.dependencies) private var dependencies
    @State private var model: ShelfModel?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ShelfHeader(summary: model?.content?.summary)
                        .id(Self.top)
                    switch model?.state ?? .loading {
                    case let .loaded(content):
                        if let model {
                            ShelfBooks(model: model, content: content, onAddBook: onAddBook)
                        }
                    case .loading:
                        ShelfSkeleton()
                    case .failed:
                        EmptyView() // ticket 031
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .onChange(of: scrollToTop) {
                withAnimation(.snappy) { proxy.scrollTo(Self.top, anchor: .top) }
            }
            .scrollDismissesKeyboard(.immediately)
            .onChange(of: reload) {
                Task { await model?.refresh() }
            }
            .onChange(of: model?.found) { _, found in
                guard let found else { return }
                let text = found.isEmpty ? ShelfEmptySearch(query: model?.query ?? "").title : found.foundLine
                AccessibilityNotification.Announcement(text).post()
            }
        }
        .task {
            let model = model ?? ShelfModel(api: dependencies.api)
            self.model = model
            await model.load()
        }
    }

    private static let top = "shelf-top"
}

/// The search field and either the whole shelf or what the search found (boards «9», «15»).
private struct ShelfBooks: View {
    @Bindable var model: ShelfModel
    let content: ShelfContent
    let onAddBook: (String) -> Void

    var body: some View {
        ShelfSearchField(query: $model.query)
        if let found = model.found {
            if found.isEmpty {
                let empty = ShelfEmptySearch(query: model.query)
                NoticeCard(
                    notice: HomeContent.Notice(
                        title: empty.title, message: empty.message, action: "Добавить книгу",
                        secondaryAction: "Сбросить", hint: empty.hint
                    ),
                    icon: .search,
                    onAction: { onAddBook(empty.bookTitle) },
                    onSecondaryAction: { model.query = "" }
                )
            } else {
                rows(found.rows)
                Text(found.foundLine)
                    .font(.text(12, relativeTo: .caption))
                    .foregroundStyle(Color.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
            }
        } else {
            rows(content.rows)
        }
    }

    private func rows(_ rows: [ShelfContent.Row]) -> some View {
        ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
            ShelfRow(row: row).cascade(min(index, 6))
        }
    }
}

/// «Название или автор» in a glass field; «Очистить поиск» once something is typed.
private struct ShelfSearchField: View {
    @Binding var query: String

    var body: some View {
        HStack(spacing: 10) {
            QuestIconView(icon: .search, size: 20)
                .accessibilityHidden(true)
            TextField("Название или автор", text: $query)
                .font(.text(15, relativeTo: .body))
                .submitLabel(.search)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .accessibilityLabel("Поиск по полке")
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(Color.muted)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Очистить поиск")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, query.isEmpty ? 14 : 2)
        .frame(minHeight: 48)
        .glass(cornerRadius: 18)
    }
}

/// «Моя полка» and the summary line under it.
private struct ShelfHeader: View {
    let summary: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Моя полка")
                .font(.display(26, relativeTo: .largeTitle))
                .tracking(-0.5)
                .accessibilityAddTraits(.isHeader)
            if let summary {
                Text(summary)
                    .font(.text(13, relativeTo: .subheadline, weight: .medium))
                    .foregroundStyle(Color.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 4)
    }
}

/// A book card: cover, title, author, «★★★★☆ 480 стр. Классика 15 дек.» and «+120».
struct ShelfRow: View {
    let row: ShelfContent.Row
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 14) {
            BookCover(genre: row.genre, initial: row.initial, size: CGSize(width: 54, height: 76))
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.text(15, relativeTo: .subheadline, weight: .bold))
                Text(row.author)
                    .font(.text(13, relativeTo: .footnote))
                    .foregroundStyle(Color.muted)
                FlowLayout(spacing: 6) {
                    Text(row.stars).foregroundStyle(Color.amberInk).tracking(1)
                    ForEach(row.details, id: \.self) { Text($0) }
                }
                .font(.text(12, relativeTo: .caption))
                .foregroundStyle(Color.muted)
                .padding(.top, 4)
                if typeSize.isAccessibilitySize { xpChip.padding(.top, 6) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize { xpChip }
        }
        .padding(12)
        .glass(cornerRadius: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
    }

    private var xpChip: some View {
        Text(row.xp)
            .font(.text(12, relativeTo: .caption, weight: .bold))
            .foregroundStyle(Color.amberInk)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0xFFAA3C, opacity: 0.16)))
            .fixedSize()
    }
}

/// Five placeholder cards while the shelf loads; VoiceOver hears «Загружаем полку».
private struct ShelfSkeleton: View {
    var body: some View {
        VStack(spacing: 12) {
            ForEach(0 ..< 5, id: \.self) { _ in
                HStack(spacing: 14) {
                    SkeletonBar(width: 54, height: 76, cornerRadius: 8)
                    VStack(alignment: .leading, spacing: 8) {
                        SkeletonBar(width: 170, height: 14)
                        SkeletonBar(width: 120, height: 11)
                        SkeletonBar(width: 200, height: 10)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .glass(cornerRadius: 22)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Загружаем полку")
        .accessibilityAddTraits(.updatesFrequently)
    }
}
