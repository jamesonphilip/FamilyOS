import Foundation

enum AuditAction: String, Codable, Sendable {
    case inviteCreated = "invite_created"
    case inviteAccepted = "invite_accepted"
    case inviteRevoked = "invite_revoked"
    case memberJoined = "member_joined"
    case memberRemoved = "member_removed"
    case householdUpdated = "household_updated"
    case medicationCreated = "medication_created"
    case medicationUpdated = "medication_updated"
    case medicationDeleted = "medication_deleted"
    case medicationDoseLogged = "medication_dose_logged"
    case taskCreated = "task_created"
    case taskUpdated = "task_updated"
    case taskDeleted = "task_deleted"
    case journalEntryCreated = "journal_entry_created"
    case journalEntryDeleted = "journal_entry_deleted"
}

struct AuditEntry: Codable, Identifiable, Sendable {
    let id: UUID
    let householdId: UUID
    let actorId: UUID
    let action: AuditAction
    let targetType: String?
    let targetId: UUID?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case actorId = "actor_id"
        case action
        case targetType = "target_type"
        case targetId = "target_id"
        case createdAt = "created_at"
    }
}

protocol AuditLogServicing: Sendable {
    func log(
        householdId: UUID,
        actorId: UUID,
        action: AuditAction,
        targetType: String?,
        targetId: UUID?
    ) async

    func fetchRecentEntries(householdId: UUID, limit: Int) async throws -> [AuditEntry]
}
