import Foundation

@MainActor
final class AppViewModel: ObservableObject {
    enum Route {
        case loading
        case auth
        case onboarding
        case main
    }

    @Published private(set) var route: Route = .loading
    @Published private(set) var currentUser: AuthenticatedUser?
    @Published private(set) var household: Household?
    @Published var globalError: String?

    private let container: AppContainer

    init(container: AppContainer) {
        self.container = container
    }

    func start() async {
        route = .loading

        do {
            if let user = try await container.authService.restoreSession() {
                currentUser = user
                household = try await container.householdService.fetchCurrentHousehold(for: user.id)
                route = household == nil ? .onboarding : .main
            } else {
                route = .auth
            }
        } catch {
            globalError = AppError.from(error).localizedDescription
            route = .auth
        }
    }

    func setSignedIn(user: AuthenticatedUser) async {
        currentUser = user
        do {
            household = try await container.householdService.fetchCurrentHousehold(for: user.id)
            route = household == nil ? .onboarding : .main
        } catch {
            globalError = AppError.from(error).localizedDescription
            route = .onboarding
        }
    }

    func setHousehold(_ household: Household) {
        self.household = household
        route = .main
    }

    func signOut() async {
        do {
            try await container.authService.signOut()
            currentUser = nil
            household = nil
            route = .auth
        } catch {
            globalError = AppError.from(error).localizedDescription
        }
    }
}
