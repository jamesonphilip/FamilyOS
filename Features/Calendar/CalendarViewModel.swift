import Foundation

@MainActor
final class CalendarViewModel: ObservableObject {
    @Published var selectedDate: Date = Date()
    @Published var events: [CalendarEvent] = []
    @Published var familyMembers: [FamilyMember] = []
    @Published var showEditor = false
    @Published var draft = CalendarEventDraft()
    @Published var editingEvent: CalendarEvent?
    @Published var errorMessage: String?
    @Published var isLoading = false

    let user: AuthenticatedUser
    let household: Household

    private let calendarService: CalendarServicing
    private let medicationService: MedicationServicing

    init(
        user: AuthenticatedUser,
        household: Household,
        calendarService: CalendarServicing,
        medicationService: MedicationServicing
    ) {
        self.user = user
        self.household = household
        self.calendarService = calendarService
        self.medicationService = medicationService
    }

    var eventsForSelectedDate: [CalendarEvent] {
        let calendar = Calendar.current
        return events.filter { calendar.isDate($0.startAt, inSameDayAs: selectedDate) }
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            let calendar = Calendar.current
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: selectedDate)) ?? selectedDate
            let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) ?? selectedDate

            async let eventData = calendarService.fetchEvents(householdId: household.id, from: monthStart, to: monthEnd)
            async let memberData = medicationService.fetchFamilyMembers(householdId: household.id)

            events = try await eventData
            familyMembers = try await memberData
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func beginCreate() {
        editingEvent = nil
        draft = CalendarEventDraft()
        showEditor = true
    }

    func beginEdit(_ event: CalendarEvent) {
        editingEvent = event
        draft = CalendarEventDraft(
            title: event.title,
            startAt: event.startAt,
            endAt: event.endAt,
            allDay: event.allDay,
            notes: event.notes ?? "",
            location: event.location ?? "",
            assignedMemberIDs: Set(event.assignedMemberIDs)
        )
        showEditor = true
    }

    func saveDraft() async {
        do {
            if var editingEvent {
                editingEvent.title = draft.title
                editingEvent.startAt = draft.startAt
                editingEvent.endAt = draft.endAt
                editingEvent.allDay = draft.allDay
                editingEvent.notes = draft.notes.isEmpty ? nil : draft.notes
                editingEvent.location = draft.location.isEmpty ? nil : draft.location
                editingEvent.assignedMemberIDs = Array(draft.assignedMemberIDs)
                try await calendarService.updateEvent(editingEvent)
            } else {
                _ = try await calendarService.createEvent(
                    householdId: household.id,
                    createdBy: user.id,
                    draft: draft
                )
            }
            showEditor = false
            await load()
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func delete(_ event: CalendarEvent) async {
        do {
            try await calendarService.deleteEvent(id: event.id)
            events.removeAll { $0.id == event.id }
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }
}
