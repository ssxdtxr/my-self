import Foundation
import Observation

/// The «Новый трофей» form: the draft as typed, and saving it through `addBook` (spec 005).
@MainActor
@Observable
final class AddBookModel {
    enum State: Equatable {
        case editing
        case saving
        case saved(AddBookResult)
        /// Saving failed; what was typed stays.
        case failed(APIError)
    }

    /// The block over the button (board «22 · Книга не сохранилась»).
    struct SaveError: Equatable {
        var title: String
        var message: String
        /// `false` for a validation error: the reader fixes a field instead of retrying.
        var canRetry: Bool
    }

    var title = "" { didSet { draftChanged() } }
    var author = "" { didSet { draftChanged() } }
    /// As typed in the number field.
    var pages = "" { didSet { draftChanged() } }
    var genre: Genre = .fiction { didSet { draftChanged() } }
    /// 1–5
    var rating = 4 { didSet { draftChanged() } }
    var finishedAt: Date { didSet { draftChanged() } }
    private(set) var state: State = .editing
    /// What the server says the current draft gives (ticket 024); the last answer stays while a new one is on its way.
    private(set) var preview: BookPreview?

    /// The pause after the last change before asking for the preview.
    static let previewDelay: Duration = .milliseconds(300)

    /// The date picker stops at today.
    let latestDate: Date

    private let api: any QuestAPI
    private let sleep: @Sendable (Duration) async -> Void
    /// The title the form opened with (from a search with no results); not a change by itself.
    private let initialTitle: String
    private var previewTask: Task<Void, Never>?

    init(
        api: any QuestAPI,
        now: @Sendable () -> Date,
        title: String = "",
        sleep: @escaping @Sendable (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        self.api = api
        self.sleep = sleep
        initialTitle = title.trimmingCharacters(in: .whitespaces)
        self.title = initialTitle
        let today = now()
        finishedAt = today
        latestDate = today
    }

    /// The book to send, once title, author and pages are filled; the server trims and checks the rest.
    var draft: NewBook? {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty,
              !author.trimmingCharacters(in: .whitespaces).isEmpty,
              let pages = Int(pages.trimmingCharacters(in: .whitespaces))
        else { return nil }
        return NewBook(
            title: title, author: author, pages: pages, genre: genre, rating: rating,
            finishedAt: LocalDate.string(from: finishedAt)
        )
    }

    var isSaving: Bool { state == .saving }

    var canSave: Bool { draft != nil && !isSaving }

    var ratingValue: String { "\(rating) из 5" }

    /// Something was entered: closing asks «Не сохранять книгу?» first (ticket 027).
    var isChanged: Bool {
        let blank = { (text: String) in text.trimmingCharacters(in: .whitespaces).isEmpty }
        return title
            .trimmingCharacters(in: .whitespaces) != initialTitle || !blank(author) || !blank(pages) || genre !=
            .fiction || rating != 4
            || LocalDate.string(from: finishedAt) != LocalDate.string(from: latestDate)
    }

    /// «Поставить на полку · +296 XP» once the preview came, «Ставим на полку…» while saving.
    var saveTitle: String {
        if isSaving { return "Ставим на полку…" }
        if saveError?.canRetry == true { return "Повторить сохранение" }
        guard let preview else { return "Поставить на полку" }
        return "Поставить на полку · +\(preview.xp) XP"
    }

    var saveError: SaveError? {
        guard case let .failed(error) = state else { return nil }
        let title = "Книга не сохранилась"
        switch error.code {
        case .validation, .notFound, .unauthorized:
            return SaveError(title: title, message: error.message, canRetry: false)
        case .network:
            return SaveError(
                title: title,
                message: "Нет связи. Проверь интернет. Всё, что ты ввёл, на месте.",
                canRetry: true
            )
        case .unavailable, .server:
            return SaveError(title: title, message: "Сервер не ответил. Всё, что ты ввёл, на месте.", canRetry: true)
        }
    }

    var newAuthorHint: String? {
        preview?.newAuthor == true ? "Новый автор! Откроется карточка в коллекции" : nil
    }

    func adjustRating(by step: Int) {
        rating = min(max(rating + step, 1), 5)
    }

    /// Asks for the preview `previewDelay` after the last change; an answer for an older draft is dropped.
    private func draftChanged() {
        // A validation error is about a field: changing one clears it. A connection error waits for the retry.
        if saveError?.canRetry == false { state = .editing }
        previewTask?.cancel()
        guard let draft else {
            preview = nil
            return
        }
        previewTask = Task { [api, sleep] in
            await sleep(Self.previewDelay)
            guard !Task.isCancelled else { return }
            let answer = try? await api.previewBook(draft)
            guard !Task.isCancelled, self.draft == draft else { return }
            // A failed preview just shows no number; saving still works.
            self.preview = answer
        }
    }

    /// «Поставить на полку»: a second tap while saving sends nothing.
    func save() async {
        guard canSave, let draft else { return }
        state = .saving
        do {
            state = try await .saved(api.addBook(draft))
        } catch let error as APIError {
            state = .failed(error)
        } catch {
            state = .failed(APIError(code: .server, message: "Ошибка на сервере"))
        }
    }
}
