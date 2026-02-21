import Foundation

final class SupabaseCalendarService: CalendarServicing {
    private let provider: SupabaseClientProvider

    init(provider: SupabaseClientProvider) {
        self.provider = provider
    }

    func fetchEvents(householdId: UUID, from: Date, to: Date) async throws -> [CalendarEvent] {
        try await provider.client.database
            .from(SupabaseTable.calendarEvents)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .gte("start_at", value: ISO8601DateFormatter().string(from: from))
            .lte("start_at", value: ISO8601DateFormatter().string(from: to))
            .order("start_at", ascending: true)
            .execute()
            .value
    }

    func createEvent(householdId: UUID, createdBy: UUID, draft: CalendarEventDraft) async throws -> CalendarEvent {
        struct EventPayload: Encodable {
            let householdId: UUID
            let title: String
            let startAt: Date
            let endAt: Date
            let allDay: Bool
            let notes: String?
            let location: String?
            let assignedMemberIDs: [UUID]
            let createdBy: UUID

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case title
                case startAt = "start_at"
                case endAt = "end_at"
                case allDay = "all_day"
                case notes
                case location
                case assignedMemberIDs = "assigned_member_ids"
                case createdBy = "created_by"
            }
        }

        let events: [CalendarEvent] = try await provider.client.database
            .from(SupabaseTable.calendarEvents)
            .insert(
                values: [
                    EventPayload(
                        householdId: householdId,
                        title: draft.title,
                        startAt: draft.startAt,
                        endAt: draft.endAt,
                        allDay: draft.allDay,
                        notes: draft.notes.isEmpty ? nil : draft.notes,
                        location: draft.location.isEmpty ? nil : draft.location,
                        assignedMemberIDs: Array(draft.assignedMemberIDs),
                        createdBy: createdBy
                    )
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let event = events.first else {
            throw AppError.network("Could not create event.")
        }

        return event
    }

    func updateEvent(_ event: CalendarEvent) async throws {
        struct EventPatch: Encodable {
            let title: String
            let startAt: Date
            let endAt: Date
            let allDay: Bool
            let notes: String?
            let location: String?
            let assignedMemberIDs: [UUID]

            enum CodingKeys: String, CodingKey {
                case title
                case startAt = "start_at"
                case endAt = "end_at"
                case allDay = "all_day"
                case notes
                case location
                case assignedMemberIDs = "assigned_member_ids"
            }
        }

        try await provider.client.database
            .from(SupabaseTable.calendarEvents)
            .update(
                values: EventPatch(
                    title: event.title,
                    startAt: event.startAt,
                    endAt: event.endAt,
                    allDay: event.allDay,
                    notes: event.notes,
                    location: event.location,
                    assignedMemberIDs: event.assignedMemberIDs
                ),
                returning: .minimal
            )
            .eq("id", value: event.id.uuidString)
            .execute()
    }

    func deleteEvent(id: UUID) async throws {
        try await provider.client.database
            .from(SupabaseTable.calendarEvents)
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }
}
