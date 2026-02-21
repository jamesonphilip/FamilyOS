import Foundation

@MainActor
final class InviteManagementViewModel: ObservableObject {
    @Published var invites: [Invite] = []
    @Published var inviteEmail = ""
    @Published var selectedRole: MembershipRole = .caregiver
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let household: Household
    private let user: AuthenticatedUser
    private let householdService: HouseholdServicing

    init(
        household: Household,
        user: AuthenticatedUser,
        householdService: HouseholdServicing
    ) {
        self.household = household
        self.user = user
        self.householdService = householdService
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            invites = try await householdService.fetchInvites(householdId: household.id)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func createInvite() async {
        isLoading = true
        defer { isLoading = false }

        do {
            _ = try await householdService.createInvite(
                householdId: household.id,
                email: inviteEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : inviteEmail,
                role: selectedRole,
                createdBy: user.id
            )
            inviteEmail = ""
            invites = try await householdService.fetchInvites(householdId: household.id)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func revoke(_ invite: Invite) async {
        do {
            try await householdService.revokeInvite(inviteId: invite.id)
            invites.removeAll { $0.id == invite.id }
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func inviteShareMessage(for invite: Invite) -> String {
        "Join \(household.name) on FamilyOS using invite code: \(invite.inviteCode)"
    }
}
