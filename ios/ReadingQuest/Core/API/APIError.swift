/// Every failed call throws this, whatever the transport. `message` is Russian and may be shown to the user.
struct APIError: Error, Equatable, Sendable {
    enum Code: String, Codable, Sendable {
        case network, unavailable, validation, server
        case notFound = "not_found"
    }

    var code: Code
    var message: String
}
