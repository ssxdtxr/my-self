@testable import ReadingQuest
import XCTest

/// Answers requests of a `URLSession` from a closure; records what was asked.
final class StubURLProtocol: URLProtocol {
    struct Answer {
        var status: Int
        var body: String
    }

    nonisolated(unsafe) static var answer: (URLRequest) throws -> Answer = { _ in Answer(status: 200, body: "{}") }
    nonisolated(unsafe) static var requests: [URLRequest] = []

    static func session() -> URLSession {
        requests = []
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override static func canInit(with _: URLRequest) -> Bool { true }
    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        var request = request
        if let stream = request.httpBodyStream {
            request.httpBody = Data(reading: stream)
        }
        Self.requests.append(request)
        do {
            let answer = try Self.answer(request)
            let response = HTTPURLResponse(
                url: request.url ?? URL(fileURLWithPath: "/"), statusCode: answer.status, httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )
            client?.urlProtocol(self, didReceive: response ?? HTTPURLResponse(), cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(answer.body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

private extension Data {
    init(reading stream: InputStream) {
        self.init()
        stream.open()
        defer { stream.close() }
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: buffer.count)
            guard read > 0 else { break }
            append(buffer, count: read)
        }
    }
}

final class HTTPQuestAPITests: XCTestCase {
    private let server = URL(string: "https://quest.example.com") ?? URL(fileURLWithPath: "/")

    private static let expectedRequests = [
        "GET https://quest.example.com/api/summary",
        "POST https://quest.example.com/api/example",
        "GET https://quest.example.com/api/books?query=%D0%BB%D0%B5%D0%BC%20%D0%B8",
        "GET https://quest.example.com/api/books",
        "POST https://quest.example.com/api/books/preview",
        "POST https://quest.example.com/api/books",
        "DELETE https://quest.example.com/api/books/b%201",
        "GET https://quest.example.com/api/authors",
        "GET https://quest.example.com/api/achievements",
    ]

    private func api(unauthorized: @escaping @Sendable () -> Void = {}) -> HTTPQuestAPI {
        HTTPQuestAPI(
            server: server, token: "secret", now: { testNow }, session: StubURLProtocol.session(),
            onUnauthorized: unauthorized
        )
    }

    private func answer(_ body: String, status: Int = 200) {
        StubURLProtocol.answer = { _ in StubURLProtocol.Answer(status: status, body: body) }
    }

    func testEveryOperationHasItsMethodAndPath() async throws {
        let api = api()
        let summary = try String(contentsOf: XCTUnwrap(
            Bundle(for: Self.self).url(forResource: "summary-demo", withExtension: "json", subdirectory: "Fixtures")
        ))
        answer(summary)
        _ = try await api.getSummary()
        _ = try await api.loadExample()
        answer(#"{"items":[],"total":0}"#)
        _ = try await api.listBooks(query: "лем и")
        _ = try await api.listBooks(query: nil)
        answer(#"{"xp":10,"newAuthor":true}"#)
        let draft = NewBook(
            title: "Дюна",
            author: "Герберт",
            pages: 688,
            genre: .fiction,
            rating: 5,
            finishedAt: "2026-12-16"
        )
        _ = try await api.previewBook(draft)
        let added201 = """
        {"book":{"id":"b1","title":"Дюна","author":"Герберт","pages":688,"genre":"Фантастика","rating":5,\
        "finishedAt":"2026-12-16","xp":10},"reward":{"xp":10,"levelUp":null,"newAuthor":true,"unlocked":[]}}
        """
        answer(added201, status: 201)
        let added = try await api.addBook(draft)
        XCTAssertEqual(added.book.id, "b1")
        answer("", status: 204)
        try await api.deleteBook(id: "b 1")
        answer("[]")
        _ = try await api.listAuthors()
        _ = try await api.listAchievements()

        let asked = StubURLProtocol.requests.map { "\($0.httpMethod ?? "") \($0.url?.absoluteString ?? "")" }
        XCTAssertEqual(asked, Self.expectedRequests)
        for request in StubURLProtocol.requests {
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer secret")
            XCTAssertEqual(request.value(forHTTPHeaderField: "X-Local-Date"), "2026-12-16")
        }
        let body = try XCTUnwrap(StubURLProtocol.requests[5].httpBody)
        XCTAssertEqual(try JSONDecoder().decode(NewBook.self, from: body), draft)
        XCTAssertEqual(StubURLProtocol.requests[5].value(forHTTPHeaderField: "Content-Type"), "application/json")
    }

    func testServerErrorsBecomeAPIErrors() async {
        let api = api()
        struct Case {
            var status: Int
            var body: String
            var error: APIError
        }
        let cases: [Case] = [
            Case(
                status: 400, body: #"{"code":"validation","message":"Укажи автора"}"#,
                error: APIError(code: .validation, message: "Укажи автора")
            ),
            Case(
                status: 404, body: #"{"code":"not_found","message":"Книга уже удалена"}"#,
                error: APIError(code: .notFound, message: "Книга уже удалена")
            ),
            Case(
                status: 503, body: "<html>busy</html>",
                error: APIError(code: .unavailable, message: "Сервер временно недоступен")
            ),
            Case(status: 502, body: "", error: APIError(code: .server, message: "Ошибка на сервере")),
            Case(status: 200, body: "not json", error: APIError(code: .server, message: "Ошибка на сервере")),
        ]
        for item in cases {
            answer(item.body, status: item.status)
            do {
                _ = try await api.listAuthors()
                XCTFail("\(item.status) should throw")
            } catch {
                XCTAssertEqual(error as? APIError, item.error, "\(item.status) \(item.body)")
            }
        }
    }

    func testNoConnectionIsNetwork() async {
        StubURLProtocol.answer = { _ in throw URLError(.notConnectedToInternet) }
        do {
            _ = try await api().getSummary()
            XCTFail("should throw")
        } catch {
            XCTAssertEqual(error as? APIError, APIError(code: .network, message: "Нет соединения с сервером"))
        }
    }

    func testUnauthorizedIsReported() async {
        let reported = expectation(description: "unauthorized")
        answer(#"{"code":"unauthorized","message":"Войди в аккаунт заново"}"#, status: 401)
        do {
            _ = try await api { reported.fulfill() }.getSummary()
            XCTFail("should throw")
        } catch {
            XCTAssertEqual(error as? APIError, APIError(code: .unauthorized, message: "Войди в аккаунт заново"))
        }
        await fulfillment(of: [reported], timeout: 1)
    }
}

final class HTTPAccountAPITests: XCTestCase {
    func testSignUpAndSignIn() async throws {
        let server = try XCTUnwrap(URL(string: "https://quest.example.com"))
        let api = HTTPAccountAPI(session: StubURLProtocol.session())
        StubURLProtocol.answer = { _ in StubURLProtocol.Answer(status: 201, body: #"{"token":"t1","name":"Лена"}"#) }
        let created = try await api.register(server: server, name: "Лена", password: "secret-123")
        XCTAssertEqual(created, AccountSession(server: server, name: "Лена", token: "t1"))
        StubURLProtocol.answer = { _ in StubURLProtocol.Answer(status: 200, body: #"{"token":"t2","name":"Лена"}"#) }
        let signed = try await api.login(server: server, name: "лена", password: "secret-123")
        XCTAssertEqual(signed.token, "t2")
        XCTAssertEqual(signed.name, "Лена")
        StubURLProtocol.answer = { _ in StubURLProtocol.Answer(status: 204, body: "") }
        await api.logout(signed)

        let paths = StubURLProtocol.requests.map { "\($0.httpMethod ?? "") \($0.url?.path ?? "")" }
        XCTAssertEqual(paths, ["POST /api/auth/register", "POST /api/auth/login", "POST /api/auth/logout"])
        let body = try XCTUnwrap(StubURLProtocol.requests[1].httpBody)
        XCTAssertEqual(
            try JSONDecoder().decode([String: String].self, from: body),
            ["name": "лена", "password": "secret-123"]
        )
        XCTAssertEqual(StubURLProtocol.requests[2].value(forHTTPHeaderField: "Authorization"), "Bearer t2")
    }

    func testAWrongPasswordKeepsTheServersText() async throws {
        let server = try XCTUnwrap(URL(string: "https://quest.example.com"))
        StubURLProtocol.answer = { _ in
            StubURLProtocol.Answer(status: 401, body: #"{"code":"unauthorized","message":"Неверное имя или пароль"}"#)
        }
        do {
            _ = try await HTTPAccountAPI(session: StubURLProtocol.session()).login(
                server: server,
                name: "a",
                password: "b"
            )
            XCTFail("should throw")
        } catch {
            XCTAssertEqual(error as? APIError, APIError(code: .unauthorized, message: "Неверное имя или пароль"))
        }
    }
}

final class ServerAddressTests: XCTestCase {
    func testNormalizes() {
        XCTAssertEqual(ServerAddress.url(from: "quest.example.com")?.absoluteString, "https://quest.example.com")
        XCTAssertEqual(
            ServerAddress.url(from: " https://quest.example.com/ ")?.absoluteString,
            "https://quest.example.com"
        )
        XCTAssertEqual(ServerAddress.url(from: "http://mac.local:8080")?.absoluteString, "http://mac.local:8080")
        XCTAssertEqual(
            ServerAddress.url(from: "https://example.com/quest/")?.absoluteString,
            "https://example.com/quest"
        )
        XCTAssertNil(ServerAddress.url(from: ""))
        XCTAssertNil(ServerAddress.url(from: "ftp://example.com"))
        XCTAssertNil(ServerAddress.url(from: "https://"))
        XCTAssertNil(ServerAddress.url(from: "не адрес"))
        XCTAssertEqual(ServerAddress.invalid, "Проверь адрес сервера")
    }
}

final class SessionStoreTests: XCTestCase {
    func testKeepsTheSessionInTheKeychain() throws {
        let store = KeychainSessionStore(service: "ReadingQuest.tests.\(UUID().uuidString)")
        XCTAssertNil(store.load())
        let session = try AccountSession(
            server: XCTUnwrap(URL(string: "https://quest.example.com")),
            name: "Лена",
            token: "t1"
        )
        store.save(session)
        XCTAssertEqual(store.load(), session)
        XCTAssertEqual(KeychainSessionStore(service: store.service).load(), session, "another instance reads it")
        store.clear()
        XCTAssertNil(store.load())
    }
}
