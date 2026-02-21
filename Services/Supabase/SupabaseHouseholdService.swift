import Foundation

final class SupabaseHouseholdService: HouseholdServicing {
    private let provider: SupabaseClientProvider

    init(provider: SupabaseClientProvider) {
        self.provider = provider
    }

    func fetchCurrentHousehold(for userId: UUID) async throws -> Household? {
        let memberships: [Membership] = try await provider.client.database
            .from(SupabaseTable.memberships)
            .select()
            .eq("user_id", value: userId.uuidString)
            .limit(1)
            .execute()
            .value

        guard let householdId = memberships.first?.householdId else {
            return nil
        }

        let households: [Household] = try await provider.client.database
            .from(SupabaseTable.households)
            .select()
            .eq("id", value: householdId.uuidString)
            .limit(1)
            .execute()
            .value

        return households.first
    }

    func createHousehold(name: String, for userId: UUID) async throws -> Household {
        struct HouseholdPayload: Encodable {
            let name: String
            let inviteCode: String
            let createdBy: UUID

            enum CodingKeys: String, CodingKey {
                case name
                case inviteCode = "invite_code"
                case createdBy = "created_by"
            }
        }

        let inviteCode = SupabaseHelpers.randomInviteCode()
        let inserted: [Household] = try await provider.client.database
            .from(SupabaseTable.households)
            .insert(
                values: [
                    HouseholdPayload(name: name, inviteCode: inviteCode, createdBy: userId)
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let household = inserted.first else {
            throw AppError.network("Could not create household.")
        }

        try await insertMembership(householdId: household.id, userId: userId, role: .owner)
        return household
    }

    func joinHousehold(inviteCode: String, userId: UUID) async throws -> Household {
        let normalized = inviteCode.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)

        let households: [Household] = try await provider.client.database
            .rpc(
                fn: "accept_invite",
                params: ["invite_code_input": normalized]
            )
            .execute()
            .value

        guard let household = households.first else {
            throw AppError.notFound("Invite code not found.")
        }
        return household
    }

    func fetchInvites(householdId: UUID) async throws -> [Invite] {
        try await provider.client.database
            .from(SupabaseTable.invites)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func createInvite(
        householdId: UUID,
        email: String?,
        role: MembershipRole,
        createdBy: UUID
    ) async throws -> Invite {
        struct InvitePayload: Encodable {
            let householdId: UUID
            let email: String?
            let inviteCode: String
            let role: MembershipRole
            let status: InviteStatus
            let createdBy: UUID
            let expiresAt: Date

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case email
                case inviteCode = "invite_code"
                case role
                case status
                case createdBy = "created_by"
                case expiresAt = "expires_at"
            }
        }

        let code = SupabaseHelpers.randomInviteCode(length: 10)
        let payload = InvitePayload(
            householdId: householdId,
            email: email,
            inviteCode: code,
            role: role,
            status: .pending,
            createdBy: createdBy,
            expiresAt: Date().addingTimeInterval(60 * 60 * 24 * 7)
        )

        let invites: [Invite] = try await provider.client.database
            .from(SupabaseTable.invites)
            .insert(values: [payload], returning: .representation)
            .execute()
            .value

        guard let invite = invites.first else {
            throw AppError.network("Could not create invite.")
        }

        return invite
    }

    func revokeInvite(inviteId: UUID) async throws {
        struct InvitePatch: Encodable {
            let status: InviteStatus
        }

        try await provider.client.database
            .from(SupabaseTable.invites)
            .update(values: InvitePatch(status: .revoked), returning: .minimal)
            .eq("id", value: inviteId.uuidString)
            .execute()
    }

    private func insertMembership(
        householdId: UUID,
        userId: UUID,
        role: MembershipRole
    ) async throws {
        struct MembershipPayload: Encodable {
            let householdId: UUID
            let userId: UUID
            let role: MembershipRole

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case userId = "user_id"
                case role
            }
        }

        try await provider.client.database
            .from(SupabaseTable.memberships)
            .insert(
                values: [
                    MembershipPayload(householdId: householdId, userId: userId, role: role)
                ],
                returning: .minimal
            )
            .execute()
    }

    private func markInviteAccepted(inviteCode: String, acceptedBy: UUID) async throws {
        struct InvitePatch: Encodable {
            let status: InviteStatus
            let acceptedBy: UUID
            let acceptedAt: Date

            enum CodingKeys: String, CodingKey {
                case status
                case acceptedBy = "accepted_by"
                case acceptedAt = "accepted_at"
            }
        }

        try await provider.client.database
            .from(SupabaseTable.invites)
            .update(
                values: InvitePatch(
                    status: .accepted,
                    acceptedBy: acceptedBy,
                    acceptedAt: Date()
                ),
                returning: .minimal
            )
            .eq("invite_code", value: inviteCode)
            .eq("status", value: InviteStatus.pending.rawValue)
            .execute()
    }
}
