/// Every failed call throws this, whatever the transport. `message` is Russian and may be shown to the user.
struct APIError: Error, Equatable, Sendable {
    enum Code: String, Codable, Sendable {
        case network, unavailable, validation, server
        /// The server does not know the session (signed out elsewhere, or never signed in).
        case unauthorized
        case notFound = "not_found"
    }

    var code: Code
    var message: String
}
