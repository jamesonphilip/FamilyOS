import Foundation
import Supabase

final class SupabaseAuditLogService: AuditLogServicing {
    private let provider: SupabaseClientProvider

    init(provider: SupabaseClientProvider) {
        self.provider = provider
    }

    /// Fire-and-forget audit write. Errors are suppressed so that a logging
    /// failure never blocks a user action.
    func log(
        householdId: UUID,
        actorId: UUID,
        action: AuditAction,
        targetType: String?,
        targetId: UUID?
    ) async {
        struct Payload: Encodable {
            let householdId: UUID
            let actorId: UUID
            let action: AuditAction
            let targetType: String?
            let targetId: UUID?

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case actorId = "actor_id"
                case action
                case targetType = "target_type"
                case targetId = "target_id"
            }
        }

        do {
            try await provider.client.database
                .from("audit_log")
                .insert(
                    values: Payload(
                        householdId: householdId,
                        actorId: actorId,
                        action: action,
                        targetType: targetType,
                        targetId: targetId
                    ),
                    returning: .minimal
                )
                .execute()
        } catch {
            // Audit logging is non-critical; swallow errors silently
        }
    }

    func fetchRecentEntries(householdId: UUID, limit: Int) async throws -> [AuditEntry] {
        try await provider.client.database
            .from("audit_log")
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("created_at", ascending: false)
            .limit(limit)
            .execute()
            .value
    }
}
