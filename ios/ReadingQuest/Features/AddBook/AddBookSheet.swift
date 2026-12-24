import SwiftUI

/// «Новый трофей» (board «7 · Добавление книги»): the book's fields and «Поставить на полку».
struct AddBookSheet: View {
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
            if model == nil { model = AddBookModel(api: dependencies.api, now: dependencies.now) }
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
                    SaveErrorBlock(error: error)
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

/// «Книга не сохранилась» with the reason, over the button.
private struct SaveErrorBlock: View {
    let error: AddBookModel.SaveError

    var body: some View {
        HStack(spacing: 12) {
            Text("!")
                .font(.display(16, relativeTo: .headline))
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(Circle().fill(LinearGradient(
                    colors: [Color(hex: 0xFF8A6E), .danger], startPoint: .topLeading, endPoint: .bottomTrailing
                )))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(error.title).font(.text(14, relativeTo: .subheadline, weight: .bold))
                Text(error.message).font(.text(12, relativeTo: .footnote))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Color(hex: 0x9C2346))
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.danger.opacity(0.08)))
        .accessibilityElement(children: .combine)
    }
}

/// A visible caption over its control. VoiceOver reads the caption as the control's label, not on its own.
private struct LabeledField<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.text(13, relativeTo: .footnote, weight: .semibold))
                .foregroundStyle(Color.muted)
                .accessibilityHidden(true)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The board's white field with a violet ring while focused.
private struct QuestTextField: View {
    let label: String
    @Binding var text: String
    let focused: Bool

    init(_ label: String, text: Binding<String>, focused: Bool) {
        self.label = label
        _text = text
        self.focused = focused
    }

    var body: some View {
        TextField("", text: $text)
            .font(.text(15, relativeTo: .body, weight: .medium))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(focused ? Color.violet : Color.ink.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: focused ? Color.violet.opacity(0.15) : .clear, radius: 0.1, x: 0, y: 0)
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .stroke(Color.violet.opacity(focused ? 0.15 : 0), lineWidth: 3)
                    .padding(-1.5)
            )
            .accessibilityLabel(label)
    }
}

/// Six genre pills; the chosen one is dark.
private struct GenrePicker: View {
    @Binding var selection: Genre
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(Genre.allCases, id: \.self) { genre in
                let selected = genre == selection
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.6)) {
                        selection = genre
                    }
                } label: {
                    Text(genre.rawValue)
                        .font(.text(13, relativeTo: .footnote, weight: .semibold))
                        .foregroundStyle(selected ? .white : Color(hex: 0x4A4460))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 36)
                        .background(Capsule().fill(selected ? Color.ink : .white))
                        .overlay(Capsule().strokeBorder(selected ? Color.ink : Color.ink.opacity(0.12)))
                        .contentShape(Capsule())
                }
                .buttonStyle(SpringPressStyle())
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// Five stars; VoiceOver gets one adjustable «Оценка, N из 5».
@MainActor
private struct RatingStars: View {
    let model: AddBookModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(1 ... 5, id: \.self) { value in
                Button {
                    model.rating = value
                } label: {
                    Image(systemName: "star.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(value <= model.rating ? Color.gold : Color.ink.opacity(0.15))
                        .scaleEffect(value == model.rating && !reduceMotion ? 1.12 : 1)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.45), value: model.rating)
        .sensoryFeedback(.selection, trigger: model.rating)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Оценка")
        .accessibilityValue(model.ratingValue)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: model.adjustRating(by: 1)
            case .decrement: model.adjustRating(by: -1)
            @unknown default: break
            }
        }
    }
}

/// «15.12.2026» in the board's field; the system date picker opens on tap.
private struct DateField: View {
    @Binding var date: Date
    let latest: Date

    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.ink.opacity(0.14))
                )
            Text(date, format: .dateTime.day(.twoDigits).month(.twoDigits).year())
                .font(.text(15, relativeTo: .body, weight: .medium))
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 14)
                .accessibilityHidden(true)
            // The real picker sits on top, drawn clear, so a tap opens it and VoiceOver reads it.
            DatePicker("Дочитал(а)", selection: $date, in: ...latest, displayedComponents: .date)
                .labelsHidden()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .colorMultiply(.clear)
        }
        .frame(minHeight: 48)
        .environment(\.locale, Locale(identifier: "ru_RU"))
    }
}
