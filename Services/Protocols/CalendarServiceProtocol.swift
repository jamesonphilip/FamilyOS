import Foundation

protocol CalendarServicing {
    func fetchEvents(householdId: UUID, from: Date, to: Date) async throws -> [CalendarEvent]
    func createEvent(householdId: UUID, createdBy: UUID, draft: CalendarEventDraft) async throws -> CalendarEvent
    func updateEvent(_ event: CalendarEvent) async throws
    func deleteEvent(id: UUID) async throws
}
