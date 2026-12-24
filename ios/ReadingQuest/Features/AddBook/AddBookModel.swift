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
        /// Saving failed; what was typed stays (ticket 025 shows it).
        case failed(APIError)
    }

    var title = ""
    var author = ""
    /// As typed in the number field.
    var pages = ""
    var genre: Genre = .fiction
    /// 1–5
    var rating = 4
    var finishedAt: Date
    private(set) var state: State = .editing

    /// The date picker stops at today.
    let latestDate: Date

    private let api: any QuestAPI

    init(api: any QuestAPI, now: @Sendable () -> Date) {
        self.api = api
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

    func adjustRating(by step: Int) {
        rating = min(max(rating + step, 1), 5)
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
