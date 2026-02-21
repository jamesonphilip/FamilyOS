import Foundation

protocol AuthServicing {
    func restoreSession() async throws -> AuthenticatedUser?
    func signIn(email: String, password: String) async throws -> AuthenticatedUser
    func signUp(email: String, password: String, fullName: String) async throws -> AuthenticatedUser
    func resetPassword(email: String) async throws
    func signOut() async throws
    func currentUser() async throws -> AuthenticatedUser?
}
