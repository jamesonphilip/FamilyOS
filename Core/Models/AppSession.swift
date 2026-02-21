import Foundation

struct AppSession: Codable, Sendable {
    let accessToken: String
    let refreshToken: String
    let userId: UUID
    let expiresAt: Date

    var isExpired: Bool {
        expiresAt <= Date()
    }
}

struct AuthenticatedUser: Sendable {
    let id: UUID
    let email: String?
}
