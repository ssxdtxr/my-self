import SwiftUI

/// «Моя полка»: every book the reader added, newest first (board «2 · Полка»).
struct ShelfView: View {
    /// Changes when the active «Полка» tab is tapped again: scroll back to the top.
    var scrollToTop = 0
    /// Changes when a book was added or removed: load the shelf again, keeping it on screen meanwhile.
    var reload = 0
    /// Opens the add-book form, with a title from an empty search.
    var onAddBook: (String) -> Void = { _ in }
    /// A book was removed: the home loads the new summary.
    var onBooksChanged: () -> Void = {}
    @Environment(\.dependencies) private var dependencies
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: ShelfModel?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ShelfHeader(summary: subtitle)
                        .id(Self.top)
                    switch model?.state ?? .loading {
                    case let .loaded(content) where content.isEmpty:
                        NoticeCard(
                            notice: ShelfContent.emptyNotice, icon: .shelf,
                            onAction: { onAddBook("") },
                            onSecondaryAction: { Task { await model?.loadExample() } }
                        )
                    case let .loaded(content):
                        if let model {
                            ShelfBooks(
                                model: model, content: content, onAddBook: onAddBook, onDeleted: onBooksChanged
                            )
                        }
                    case .loading:
                        ShelfSkeleton(accessibilityLabel: "Загружаем полку")
                    case .loadingExample:
                        ShelfSkeleton(accessibilityLabel: "Загружаем пример полки")
                    case let .failed(error):
                        HomeErrorView(
                            content: ShelfContent.loadError(error),
                            isRetrying: model?.isRetrying ?? false,
                            onRetry: { Task { await model?.retry() } }
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .animation(reduceMotion ? .easeOut(duration: 0.2) : .snappy, value: visibleIDs)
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
        .alert(
            ExampleErrorContent.title,
            isPresented: Binding(
                get: { model?.exampleError != nil },
                set: { shown in if !shown { model?.dismissExampleError() } }
            ),
            presenting: model?.exampleError
        ) { _ in
            Button("Повторить") { Task { await model?.loadExample() } }
            Button("Отмена", role: .cancel) { model?.dismissExampleError() }
        } message: { error in
            Text(error.message)
        }
        .task {
            let model = model ?? ShelfModel(api: dependencies.api)
            self.model = model
            await model.load()
        }
    }

    /// The cards on screen: a removed one leaves with an animation.
    /// The counts, or the empty shelf's invitation.
    @MainActor private var subtitle: String? {
        guard let content = model?.content else { return nil }
        return content.isEmpty ? ShelfContent.emptySubtitle : content.summary
    }

    @MainActor private var visibleIDs: [String] {
        (model?.found ?? model?.content)?.rows.map(\.id) ?? []
    }

    private static let top = "shelf-top"
}

/// The search field and either the whole shelf or what the search found (boards «9», «15»).
@MainActor
private struct ShelfBooks: View {
    @Bindable var model: ShelfModel
    let content: ShelfContent
    let onAddBook: (String) -> Void
    let onDeleted: () -> Void
    @State private var asking: ShelfContent.Row?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let error = model.deleteError {
            DeleteFailedBanner(error: error) { delete { await model.retryDelete() } }
                .transition(.opacity)
        }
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
            ShelfRow(row: row) { asking = row }
                .cascade(min(index, 6))
                .transition(reduceMotion ? .opacity : .move(edge: .leading).combined(with: .opacity))
        }
        .confirmationDialog(
            asking?.deleteQuestion ?? "",
            isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }),
            titleVisibility: .visible,
            presenting: asking
        ) { row in
            Button("Убрать", role: .destructive) { delete { await model.delete(row) } }
            Button("Отмена", role: .cancel) {}
        } message: { row in
            Text(row.deleteMessage)
        }
    }

    private func delete(_ run: @escaping @MainActor @Sendable () async -> Bool) {
        let onDeleted = onDeleted
        Task { @MainActor in
            if await run() { onDeleted() }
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
    var onDelete: () -> Void = {}
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            info
            if !typeSize.isAccessibilitySize {
                // As on the board: «+XP» with the bin under it.
                VStack(alignment: .trailing, spacing: 2) {
                    xpChip.accessibilityHidden(true)
                    trash
                }
            }
        }
        .padding(12)
        .glass(cornerRadius: 22)
    }

    private var trash: some View {
        Button(action: onDelete) {
            QuestIconView(icon: .trash, size: 22)
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(row.deleteLabel)
        .padding(.trailing, -8)
        .padding(.bottom, typeSize.isAccessibilitySize ? 0 : -8)
    }

    /// Everything but the bin: one phrase for VoiceOver, with «Удалить» in the rotor.
    private var info: some View {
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
                if typeSize.isAccessibilitySize {
                    HStack {
                        xpChip
                        Spacer()
                        trash
                    }
                    .padding(.top, 6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityAction(named: "Удалить", onDelete)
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
    let accessibilityLabel: String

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
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

/// «!», «Непобедимый» осталась на полке», why, and «Повторить» (board «23»).
private struct DeleteFailedBanner: View {
    let error: ShelfDeleteError
    let onRetry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text("!")
                .font(.display(18, relativeTo: .headline))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.danger))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(error.title)
                    .font(.text(14, relativeTo: .subheadline, weight: .bold))
                Text(error.message)
                    .font(.text(12, relativeTo: .footnote))
                    .foregroundStyle(Color.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button("Повторить", action: onRetry)
                .font(.text(13, relativeTo: .subheadline, weight: .bold))
                .foregroundStyle(Color.violetDeep)
                .frame(minHeight: 44)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glass(cornerRadius: 20, tint: Color(hex: 0xFFE8EE, opacity: 0.85))
        .onAppear {
            AccessibilityNotification.Announcement("\(error.title). \(error.message)").post()
        }
    }
}
