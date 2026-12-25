import Foundation

/// Sends JSON requests to the server and turns every failure into `APIError` (docs/api.md, «Accounts and HTTP»).
struct HTTPTransport: Sendable {
    var server: URL
    var session: URLSession
    var headers: [String: String] = [:]

    private static let noConnection = APIError(code: .network, message: "Нет соединения с сервером")
    private static let unavailable = APIError(code: .unavailable, message: "Сервер временно недоступен")
    private static let broken = APIError(code: .server, message: "Ошибка на сервере")

    func send<Answer: Decodable>(
        _ method: String,
        _ path: String,
        query: [URLQueryItem] = [],
        body: (some Encodable)? = String?.none
    ) async throws -> Answer {
        let data = try await raw(method, path, query: query, body: body)
        do {
            return try JSONDecoder().decode(Answer.self, from: data)
        } catch {
            throw Self.broken
        }
    }

    /// For answers without a body (204).
    func send(_ method: String, _ path: String, body: (some Encodable)? = String?.none) async throws {
        _ = try await raw(method, path, query: [], body: body)
    }

    private func raw(
        _ method: String,
        _ path: String,
        query: [URLQueryItem],
        body: (some Encodable)?
    ) async throws -> Data {
        var components = URLComponents(url: server.appending(path: path), resolvingAgainstBaseURL: false)
        components?.queryItems = query.isEmpty ? nil : query
        guard let url = components?.url else { throw Self.broken }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        for (name, value) in headers {
            request.setValue(value, forHTTPHeaderField: name)
        }
        if let body {
            request.httpBody = try JSONEncoder().encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw Self.noConnection
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200 ..< 300).contains(status) else { throw Self.error(status: status, data: data) }
        return data
    }

    private struct ErrorBody: Decodable {
        var code: APIError.Code
        var message: String
    }

    private static func error(status: Int, data: Data) -> APIError {
        if let body = try? JSONDecoder().decode(ErrorBody.self, from: data) {
            return APIError(code: body.code, message: body.message)
        }
        return status == 503 ? unavailable : broken
    }
}
