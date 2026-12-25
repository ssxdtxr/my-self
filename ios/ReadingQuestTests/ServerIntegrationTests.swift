@testable import ReadingQuest
import XCTest

/// The HTTP client against a real local server. Runs with `make integration`, which starts `server/` and passes its
/// address in `RQ_SERVER_URL`; skipped otherwise.
final class ServerIntegrationTests: XCTestCase {
    private func server() throws -> URL {
        guard let address = ProcessInfo.processInfo.environment["RQ_SERVER_URL"],
              let server = URL(string: address)
        else {
            throw XCTSkip("RQ_SERVER_URL is not set: run make integration")
        }
        return server
    }

    func testSignUpAddABookAndSignOut() async throws {
        let server = try server()
        let accounts = HTTPAccountAPI()
        let name = "test-\(UUID().uuidString.prefix(8))"
        let session = try await accounts.register(server: server, name: name, password: "secret-123")
        XCTAssertEqual(session.name, name)

        let today = Date()
        let api = HTTPQuestAPI(server: server, token: session.token, now: { today })
        let empty = try await api.getSummary()
        XCTAssertEqual(empty.bookCount, 0)

        let book = NewBook(
            title: "Дюна", author: "Фрэнк  Герберт", pages: 688, genre: .fiction, rating: 5,
            finishedAt: LocalDate.string(from: today)
        )
        let preview = try await api.previewBook(book)
        let added = try await api.addBook(book)
        XCTAssertEqual(added.reward.xp, preview.xp)
        XCTAssertEqual(added.book.author, "Фрэнк Герберт")
        XCTAssertEqual(added.reward.unlocked, ["Первая страница", "Тяжеловес"])

        let summary = try await api.getSummary()
        XCTAssertEqual(summary.bookCount, 1)
        XCTAssertEqual(summary.recentBooks.first?.title, "Дюна")
        let authors = try await api.listAuthors()
        XCTAssertEqual(authors.first?.name, "Фрэнк Герберт")
        let achievements = try await api.listAchievements()
        XCTAssertEqual(achievements.filter(\.unlocked).count, 2)

        try await api.deleteBook(id: added.book.id)
        let example = try await api.loadExample()
        XCTAssertEqual(example.bookCount, 9)

        await accounts.logout(session)
        do {
            _ = try await api.getSummary()
            XCTFail("the token is gone")
        } catch {
            XCTAssertEqual((error as? APIError)?.code, .unauthorized)
        }
        let again = try await accounts.login(server: server, name: name.uppercased(), password: "secret-123")
        XCTAssertEqual(again.name, name)
    }

    func testTheServerRefusesABadBook() async throws {
        let server = try server()
        let session = try await HTTPAccountAPI().register(
            server: server, name: "test-\(UUID().uuidString.prefix(8))", password: "secret-123"
        )
        let api = HTTPQuestAPI(server: server, token: session.token, now: { Date() })
        do {
            _ = try await api.addBook(
                NewBook(title: " ", author: "А", pages: 1, genre: .poetry, rating: 1, finishedAt: "2026-01-01")
            )
            XCTFail("an empty title is refused")
        } catch {
            XCTAssertEqual(error as? APIError, APIError(code: .validation, message: "Укажи название книги"))
        }
    }
}
