import Foundation

@MainActor
final class OnboardingViewModel: ObservableObject {
    enum Mode: String, CaseIterable, Identifiable {
        case create
        case join

        var id: String { rawValue }
    }

    @Published var mode: Mode = .create
    @Published var householdName = ""
    @Published var inviteCode = ""
    @Published var isLoading = false
    @Published var errorMessage: String?

    let user: AuthenticatedUser

    private let householdService: HouseholdServicing
    private let onCompleted: @Sendable (Household) -> Void

    init(
        user: AuthenticatedUser,
        householdService: HouseholdServicing,
        onCompleted: @escaping @Sendable (Household) -> Void
    ) {
        self.user = user
        self.householdService = householdService
        self.onCompleted = onCompleted
    }

    func submit() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let household: Household
            switch mode {
            case .create:
                let name = householdName.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else {
                    throw AppError.validation("Household name is required.")
                }
                household = try await householdService.createHousehold(name: name, for: user.id)

            case .join:
                let code = inviteCode.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !code.isEmpty else {
                    throw AppError.validation("Invite code is required.")
                }
                household = try await householdService.joinHousehold(inviteCode: code, userId: user.id)
            }

            onCompleted(household)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }
}
