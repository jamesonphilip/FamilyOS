import Foundation
import Supabase

final class SupabaseAuthService: AuthServicing {
    private let provider: SupabaseClientProvider
    private let sessionStore: SessionStoring

    init(provider: SupabaseClientProvider, sessionStore: SessionStoring) {
        self.provider = provider
        self.sessionStore = sessionStore
    }

    func restoreSession() async throws -> AuthenticatedUser? {
        guard let stored = try sessionStore.load() else {
            return nil
        }

        do {
            _ = try await provider.client.auth.setSession(
                accessToken: stored.accessToken,
                refreshToken: stored.refreshToken
            )
            return AuthenticatedUser(id: stored.userId, email: nil)
        } catch {
            try sessionStore.clear()
            throw AppError.unauthorized
        }
    }

    func signIn(email: String, password: String) async throws -> AuthenticatedUser {
        let session = try await provider.client.auth.signIn(
            email: email,
            password: password
        )

        try persist(session: session)
        return AuthenticatedUser(id: session.user.id, email: session.user.email)
    }

    func signUp(email: String, password: String, fullName: String) async throws -> AuthenticatedUser {
        let response = try await provider.client.auth.signUp(
            email: email,
            password: password
        )

        let user: User
        if let session = response.session {
            try persist(session: session)
            user = session.user
        } else {
            let signedIn = try await signIn(email: email, password: password)
            try await upsertProfile(id: signedIn.id, email: email, fullName: fullName)
            return signedIn
        }

        try await upsertProfile(id: user.id, email: user.email, fullName: fullName)
        return AuthenticatedUser(id: user.id, email: user.email)
    }

    func resetPassword(email: String) async throws {
        try await provider.client.auth.resetPasswordForEmail(email)
    }

    func signOut() async throws {
        try await provider.client.auth.signOut()
        try sessionStore.clear()
    }

    func currentUser() async throws -> AuthenticatedUser? {
        if let stored = try sessionStore.load() {
            return AuthenticatedUser(id: stored.userId, email: nil)
        }
        return nil
    }

    private func persist(session: Session) throws {
        let expiresAt: Date
        if let epoch = session.expiresAt {
            expiresAt = Date(timeIntervalSince1970: TimeInterval(epoch))
        } else {
            expiresAt = Date().addingTimeInterval(TimeInterval(session.expiresIn))
        }

        let appSession = AppSession(
            accessToken: session.accessToken,
            refreshToken: session.refreshToken,
            userId: session.user.id,
            expiresAt: expiresAt
        )
        try sessionStore.save(appSession)
    }

    private func upsertProfile(id: UUID, email: String?, fullName: String) async throws {
        struct ProfilePayload: Encodable {
            let id: UUID
            let email: String?
            let fullName: String

            enum CodingKeys: String, CodingKey {
                case id
                case email
                case fullName = "full_name"
            }
        }

        try await provider.client.database
            .from(SupabaseTable.profiles)
            .upsert(
                values: [
                    ProfilePayload(id: id, email: email, fullName: fullName)
                ],
                returning: .minimal
            )
            .execute()
    }
}
