import Foundation

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var fullName = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var infoMessage: String?

    private let authService: AuthServicing
    private let onSignedIn: @Sendable (AuthenticatedUser) async -> Void

    init(
        authService: AuthServicing,
        onSignedIn: @escaping @Sendable (AuthenticatedUser) async -> Void
    ) {
        self.authService = authService
        self.onSignedIn = onSignedIn
    }

    func signIn() async {
        guard validateLoginFields() else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let user = try await authService.signIn(email: email, password: password)
            await onSignedIn(user)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func signUp() async {
        guard validateSignupFields() else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let user = try await authService.signUp(
                email: email,
                password: password,
                fullName: fullName
            )
            await onSignedIn(user)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func sendPasswordReset() async {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Enter your email first."
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await authService.resetPassword(email: email)
            infoMessage = "Password reset email sent."
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    private func validateLoginFields() -> Bool {
        if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "Email is required."
            return false
        }
        if password.count < 8 {
            errorMessage = "Password must be at least 8 characters."
            return false
        }
        return true
    }

    private func validateSignupFields() -> Bool {
        if fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errorMessage = "Name is required."
            return false
        }
        return validateLoginFields()
    }
}
