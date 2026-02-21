import XCTest
@testable import FamilyOS

@MainActor
final class AuthViewModelTests: XCTestCase {
    func testSignInSuccessCallsCallback() async {
        let mockAuth = MockAuthService()
        let expectedUser = AuthenticatedUser(id: UUID(), email: "parent@example.com")
        mockAuth.signInUser = expectedUser

        var callbackUser: AuthenticatedUser?
        let viewModel = AuthViewModel(authService: mockAuth) { user in
            callbackUser = user
        }

        viewModel.email = "parent@example.com"
        viewModel.password = "supersecure"

        await viewModel.signIn()

        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(callbackUser?.id, expectedUser.id)
    }

    func testSignInValidationFailsWithShortPassword() async {
        let mockAuth = MockAuthService()
        let viewModel = AuthViewModel(authService: mockAuth) { _ in }

        viewModel.email = "parent@example.com"
        viewModel.password = "123"

        await viewModel.signIn()

        XCTAssertEqual(viewModel.errorMessage, "Password must be at least 8 characters.")
    }
}
