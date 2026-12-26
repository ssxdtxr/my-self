import SwiftUI

/// «Новый трофей» (board «7 · Добавление книги»): the book's fields and «Поставить на полку».
struct AddBookSheet: View {
    /// The title to start with: «Добавить книгу» from a search with no results.
    var title = ""
    /// The book is on the shelf; the sheet closes itself.
    var onSaved: (AddBookResult) -> Void = { _ in }
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @State private var model: AddBookModel?
    @State private var askingToDiscard = false

    var body: some View {
        Group {
            if let model {
                // The stack only makes the keyboard toolbar («Готово» over the number pad) work in a sheet.
                NavigationStack {
                    AddBookForm(model: model, onClose: { close(model) })
                        .toolbar(.hidden, for: .navigationBar)
                }
                // With something typed, a swipe down asks first instead of closing.
                .interactiveDismissDisabled(model.isSaving || model.isChanged)
                .background {
                    DismissAttempts { if !model.isSaving { askingToDiscard = true } }
                }
                .confirmationDialog("Не сохранять книгу?", isPresented: $askingToDiscard, titleVisibility: .visible) {
                    Button("Не сохранять", role: .destructive) { dismiss() }
                    Button("Продолжить", role: .cancel) {}
                } message: {
                    Text("Всё, что ты ввёл, пропадёт.")
                }
                .onChange(of: model.state) {
                    if case let .saved(result) = model.state {
                        onSaved(result)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground {
            LinearGradient(colors: [.white, Color(hex: 0xF6F3FF)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .presentationCornerRadius(36)
        .onAppear {
            if model == nil { model = AddBookModel(api: dependencies.api, now: dependencies.now, title: title) }
        }
    }

    @MainActor private func close(_ model: AddBookModel) {
        if model.isChanged { askingToDiscard = true } else { dismiss() }
    }
}

private enum Field: Hashable {
    case title, author, pages
}

@MainActor
private struct AddBookForm: View {
    @Bindable var model: AddBookModel
    var onClose: () -> Void
    @FocusState private var focus: Field?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                LabeledField("Название книги") {
                    QuestTextField("Название книги", text: $model.title, focused: focus == .title)
                        .focused($focus, equals: .title)
                        .submitLabel(.next)
                        .onSubmit { focus = .author }
                }
                pair {
                    LabeledField("Автор") {
                        QuestTextField("Автор", text: $model.author, focused: focus == .author)
                            .focused($focus, equals: .author)
                            .submitLabel(.next)
                            .onSubmit { focus = .pages }
                    }
                } second: {
                    LabeledField("Страниц") {
                        QuestTextField("Страниц", text: $model.pages, focused: focus == .pages)
                            .focused($focus, equals: .pages)
                            .keyboardType(.numberPad)
                    }
                    .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 110)
                }
                LabeledField("Жанр") {
                    GenrePicker(selection: $model.genre)
                        .onChange(of: model.genre) { focus = nil }
                }
                pair {
                    LabeledField("Оценка") {
                        RatingStars(model: model)
                            .onChange(of: model.rating) { focus = nil }
                    }
                } second: {
                    LabeledField("Дочитал(а)") {
                        DateField(date: $model.finishedAt, latest: model.latestDate)
                            .onChange(of: model.finishedAt) { focus = nil }
                    }
                    .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 160)
                }
                if let hint = model.newAuthorHint {
                    Text(hint)
                        .font(.text(13, relativeTo: .footnote))
                        .foregroundStyle(Color.muted)
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                        .transition(.opacity)
                }
                if let error = model.saveError {
                    ErrorNote(title: error.title, message: error.message)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
                if typeSize.isAccessibilitySize {
                    // Large text: a pinned button would cover the fields, so it ends the form instead.
                    saveButton.padding(.top, 8)
                }
            }
            .disabled(model.isSaving)
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 12)
            // A tap on an empty spot puts the keyboard away; fields and buttons above it keep their own taps.
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { focus = nil }
            }
        }
        .scrollBounceBehavior(.always)
        .animation(.snappy, value: model.saveError)
        .onChange(of: model.saveError) {
            if let error = model.saveError {
                AccessibilityNotification.Announcement("\(error.title). \(error.message)").post()
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .background {
            LinearGradient(colors: [.white, Color(hex: 0xF6F3FF)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !typeSize.isAccessibilitySize {
                saveButton
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 12)
                    .background {
                        Color(hex: 0xF8F6FF).opacity(0.97).ignoresSafeArea()
                            .overlay(alignment: .top) { Divider().opacity(0.5) }
                    }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                if focus == .pages {
                    Spacer()
                    Button("Готово") { focus = nil }
                }
            }
        }
        .task {
            // The keyboard comes up once the sheet has risen.
            try? await Task.sleep(for: .milliseconds(450))
            focus = .title
        }
    }

    private var header: some View {
        HStack {
            Text("Новый трофей")
                .font(.display(20, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.ink.opacity(0.05)))
                    .overlay(Circle().strokeBorder(Color.ink.opacity(0.08)))
            }
            .accessibilityLabel("Закрыть")
            .disabled(model.isSaving)
        }
    }

    private var saveButton: some View {
        Button {
            focus = nil
            Task { await model.save() }
        } label: {
            HStack(spacing: 10) {
                if model.isSaving { ProgressView().tint(Color.ink) }
                Text(model.saveTitle)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: model.saveTitle)
            }
        }
        .buttonStyle(CTAButtonStyle())
        .disabled(!model.canSave)
        // Disabled reads as muted, not see-through: the pinned bar lies over the form.
        .saturation(model.canSave || model.isSaving ? 1 : 0.15)
        .opacity(model.canSave || model.isSaving ? 1 : 0.7)
        .accessibilityLabel(model.saveTitle)
    }

    /// Two fields side by side, or one under the other at accessibility sizes.
    @ViewBuilder
    private func pair(@ViewBuilder _ first: () -> some View, @ViewBuilder second: () -> some View) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 14) { first(); second() }
        } else {
            HStack(alignment: .bottom, spacing: 10) { first(); second() }
        }
    }
}
