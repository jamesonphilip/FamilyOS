import Foundation

enum MembershipRole: String, Codable, CaseIterable, Sendable {
    case owner
    case caregiver
}

enum InviteStatus: String, Codable, CaseIterable, Sendable {
    case pending
    case accepted
    case expired
    case revoked
}

enum TaskStatus: String, Codable, CaseIterable, Sendable {
    case todo
    case inProgress = "in_progress"
    case done
}

enum MedicationLogStatus: String, Codable, CaseIterable, Sendable {
    case taken
    case skipped
}

enum MedicationFrequency: String, Codable, CaseIterable, Sendable {
    case interval
    case daily
    case weekly
}

struct UserProfile: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var email: String?
    var fullName: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case email
        case fullName = "full_name"
        case createdAt = "created_at"
    }
}

struct Household: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    let inviteCode: String
    let createdBy: UUID
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case inviteCode = "invite_code"
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

struct Membership: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    let userId: UUID
    let role: MembershipRole
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case userId = "user_id"
        case role
        case createdAt = "created_at"
    }
}

struct FamilyMember: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    var name: String
    var avatarURL: String?
    let createdBy: UUID
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case name
        case avatarURL = "avatar_url"
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

struct CalendarEvent: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    var title: String
    var startAt: Date
    var endAt: Date
    var allDay: Bool
    var notes: String?
    var location: String?
    var assignedMemberIDs: [UUID]
    let createdBy: UUID
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case title
        case startAt = "start_at"
        case endAt = "end_at"
        case allDay = "all_day"
        case notes
        case location
        case assignedMemberIDs = "assigned_member_ids"
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct JournalEntry: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    let authorId: UUID
    var note: String
    var photoURLs: [String]
    var taggedMemberIDs: [UUID]
    var entryAt: Date
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case authorId = "author_id"
        case note
        case photoURLs = "photo_urls"
        case taggedMemberIDs = "tagged_member_ids"
        case entryAt = "entry_at"
        case createdAt = "created_at"
    }
}

struct Medication: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    let familyMemberId: UUID
    var name: String
    var dosage: String
    var instructions: String
    let createdBy: UUID
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case familyMemberId = "family_member_id"
        case name
        case dosage
        case instructions
        case createdBy = "created_by"
        case createdAt = "created_at"
    }
}

struct MedicationSchedule: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    let medicationId: UUID
    var frequency: MedicationFrequency
    var intervalHours: Int?
    var timesOfDay: [String]
    var startDate: Date
    var endDate: Date?
    var timeZoneIdentifier: String
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case medicationId = "medication_id"
        case frequency
        case intervalHours = "interval_hours"
        case timesOfDay = "times_of_day"
        case startDate = "start_date"
        case endDate = "end_date"
        case timeZoneIdentifier = "time_zone_identifier"
        case createdAt = "created_at"
    }
}

struct MedicationLog: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    let medicationId: UUID
    let familyMemberId: UUID
    let status: MedicationLogStatus
    let takenAt: Date
    let loggedBy: UUID
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case medicationId = "medication_id"
        case familyMemberId = "family_member_id"
        case status
        case takenAt = "taken_at"
        case loggedBy = "logged_by"
        case createdAt = "created_at"
    }
}

struct TaskItem: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    var title: String
    var notes: String?
    var dueAt: Date?
    var assigneeMemberId: UUID?
    var status: TaskStatus
    let createdBy: UUID
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case title
        case notes
        case dueAt = "due_at"
        case assigneeMemberId = "assignee_member_id"
        case status
        case createdBy = "created_by"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct Invite: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let householdId: UUID
    var email: String?
    var inviteCode: String
    var role: MembershipRole
    var status: InviteStatus
    let createdBy: UUID
    var acceptedBy: UUID?
    var acceptedAt: Date?
    let expiresAt: Date
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case householdId = "household_id"
        case email
        case inviteCode = "invite_code"
        case role
        case status
        case createdBy = "created_by"
        case acceptedBy = "accepted_by"
        case acceptedAt = "accepted_at"
        case expiresAt = "expires_at"
        case createdAt = "created_at"
    }
}

struct NotificationItem: Codable, Identifiable, Hashable, Sendable {
    let id: UUID
    let title: String
    let body: String
    let createdAt: Date
    let relatedType: String
    let relatedId: String?
}

struct CalendarEventDraft: Sendable {
    var title = ""
    var startAt = Date()
    var endAt = Date().addingTimeInterval(60 * 60)
    var allDay = false
    var notes = ""
    var location = ""
    var assignedMemberIDs: Set<UUID> = []
}

struct JournalDraft: Sendable {
    var note = ""
    var date = Date()
    var taggedMemberIDs: Set<UUID> = []
}

struct MedicationDraft: Sendable {
    var familyMemberId: UUID?
    var name = ""
    var dosage = ""
    var instructions = ""
    var frequency: MedicationFrequency = .daily
    var intervalHours = 8
    var timesOfDay: [String] = ["08:00"]
    var startDate = Date()
    var endDate: Date? = nil
}

struct TaskDraft: Sendable {
    var title = ""
    var notes = ""
    var dueAt: Date? = nil
    var assigneeMemberId: UUID? = nil
    var status: TaskStatus = .todo
}

struct FamilyMemberDraft: Sendable {
    var name = ""
    var avatarURL: String? = nil
}
