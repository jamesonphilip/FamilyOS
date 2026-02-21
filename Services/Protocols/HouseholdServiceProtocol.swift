import Foundation

protocol HouseholdServicing {
    func fetchCurrentHousehold(for userId: UUID) async throws -> Household?
    func createHousehold(name: String, for userId: UUID) async throws -> Household
    func joinHousehold(inviteCode: String, userId: UUID) async throws -> Household
    func fetchInvites(householdId: UUID) async throws -> [Invite]
    func createInvite(householdId: UUID, email: String?, role: MembershipRole, createdBy: UUID) async throws -> Invite
    func revokeInvite(inviteId: UUID) async throws
}
