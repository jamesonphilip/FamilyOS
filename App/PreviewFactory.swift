import Foundation
import UIKit

@MainActor
enum PreviewFactory {
    static let container: AppContainer = {
        let auth = PreviewAuthService()
        let household = PreviewHouseholdService()
        let calendar = PreviewCalendarService()
        let journal = PreviewJournalService()
        let meds = PreviewMedicationService()
        let tasks = PreviewTaskService()
        let notifications = LocalNotificationService(store: InAppNotificationStore())
        return AppContainer(
            authService: auth,
            householdService: household,
            calendarService: calendar,
            journalService: journal,
            medicationService: meds,
            taskService: tasks,
            notificationService: notifications
        )
    }()
}

private final class PreviewAuthService: AuthServicing {
    private let user = AuthenticatedUser(id: UUID(), email: "preview@familyos.app")

    func restoreSession() async throws -> AuthenticatedUser? { user }
    func signIn(email: String, password: String) async throws -> AuthenticatedUser { user }
    func signUp(email: String, password: String, fullName: String) async throws -> AuthenticatedUser { user }
    func resetPassword(email: String) async throws {}
    func signOut() async throws {}
    func currentUser() async throws -> AuthenticatedUser? { user }
}

private final class PreviewHouseholdService: HouseholdServicing {
    private let household = Household(
        id: UUID(),
        name: "The Sample Family",
        inviteCode: "PREVIEW1",
        createdBy: UUID(),
        createdAt: Date()
    )

    func fetchCurrentHousehold(for userId: UUID) async throws -> Household? { household }
    func createHousehold(name: String, for userId: UUID) async throws -> Household { household }
    func joinHousehold(inviteCode: String, userId: UUID) async throws -> Household { household }
    func fetchInvites(householdId: UUID) async throws -> [Invite] { [] }
    func createInvite(householdId: UUID, email: String?, role: MembershipRole, createdBy: UUID) async throws -> Invite {
        Invite(
            id: UUID(),
            householdId: householdId,
            email: email,
            inviteCode: "ABC12345",
            role: role,
            status: .pending,
            createdBy: createdBy,
            acceptedBy: nil,
            acceptedAt: nil,
            expiresAt: Date().addingTimeInterval(86_400),
            createdAt: Date()
        )
    }
    func revokeInvite(inviteId: UUID) async throws {}
}

private final class PreviewCalendarService: CalendarServicing {
    func fetchEvents(householdId: UUID, from: Date, to: Date) async throws -> [CalendarEvent] {
        [
            CalendarEvent(
                id: UUID(),
                householdId: householdId,
                title: "Pediatrician check-up",
                startAt: Date().addingTimeInterval(7200),
                endAt: Date().addingTimeInterval(10800),
                allDay: false,
                notes: "Bring insurance card",
                location: "Main St Clinic",
                assignedMemberIDs: [],
                createdBy: UUID(),
                createdAt: Date(),
                updatedAt: Date()
            )
        ]
    }

    func createEvent(householdId: UUID, createdBy: UUID, draft: CalendarEventDraft) async throws -> CalendarEvent {
        CalendarEvent(
            id: UUID(),
            householdId: householdId,
            title: draft.title,
            startAt: draft.startAt,
            endAt: draft.endAt,
            allDay: draft.allDay,
            notes: draft.notes,
            location: draft.location,
            assignedMemberIDs: Array(draft.assignedMemberIDs),
            createdBy: createdBy,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func updateEvent(_ event: CalendarEvent) async throws {}
    func deleteEvent(id: UUID) async throws {}
}

private final class PreviewJournalService: JournalServicing {
    func fetchEntries(householdId: UUID, limit: Int) async throws -> [JournalEntry] {
        [
            JournalEntry(
                id: UUID(),
                householdId: householdId,
                authorId: UUID(),
                note: "First bike ride without training wheels!",
                photoURLs: [],
                taggedMemberIDs: [],
                entryAt: Date().addingTimeInterval(-3_600),
                createdAt: Date()
            )
        ]
    }

    func createEntry(
        householdId: UUID,
        authorId: UUID,
        note: String,
        entryAt: Date,
        taggedMemberIDs: [UUID],
        images: [UIImage]
    ) async throws -> JournalEntry {
        JournalEntry(
            id: UUID(),
            householdId: householdId,
            authorId: authorId,
            note: note,
            photoURLs: [],
            taggedMemberIDs: taggedMemberIDs,
            entryAt: entryAt,
            createdAt: Date()
        )
    }

    func deleteEntry(id: UUID) async throws {}

    func downloadImage(from remotePath: String) async throws -> UIImage {
        UIImage(systemName: "photo") ?? UIImage()
    }
}

private final class PreviewMedicationService: MedicationServicing {
    private let memberId = UUID()
    private let medId = UUID()

    func fetchFamilyMembers(householdId: UUID) async throws -> [FamilyMember] {
        [
            FamilyMember(
                id: memberId,
                householdId: householdId,
                name: "Avery",
                avatarURL: nil,
                createdBy: UUID(),
                createdAt: Date()
            )
        ]
    }

    func createFamilyMember(householdId: UUID, createdBy: UUID, draft: FamilyMemberDraft) async throws -> FamilyMember {
        FamilyMember(
            id: UUID(),
            householdId: householdId,
            name: draft.name,
            avatarURL: draft.avatarURL,
            createdBy: createdBy,
            createdAt: Date()
        )
    }

    func fetchMedications(householdId: UUID) async throws -> [Medication] {
        [
            Medication(
                id: medId,
                householdId: householdId,
                familyMemberId: memberId,
                name: "Amoxicillin",
                dosage: "10 ml",
                instructions: "After breakfast",
                createdBy: UUID(),
                createdAt: Date()
            )
        ]
    }

    func fetchSchedules(householdId: UUID) async throws -> [MedicationSchedule] {
        [
            MedicationSchedule(
                id: UUID(),
                householdId: householdId,
                medicationId: medId,
                frequency: .daily,
                intervalHours: nil,
                timesOfDay: ["08:00", "20:00"],
                startDate: Date(),
                endDate: nil,
                timeZoneIdentifier: TimeZone.current.identifier,
                createdAt: Date()
            )
        ]
    }

    func fetchLogs(householdId: UUID, since: Date) async throws -> [MedicationLog] { [] }

    func createMedication(householdId: UUID, createdBy: UUID, draft: MedicationDraft) async throws -> (Medication, MedicationSchedule) {
        let medication = Medication(
            id: UUID(),
            householdId: householdId,
            familyMemberId: draft.familyMemberId ?? memberId,
            name: draft.name,
            dosage: draft.dosage,
            instructions: draft.instructions,
            createdBy: createdBy,
            createdAt: Date()
        )

        let schedule = MedicationSchedule(
            id: UUID(),
            householdId: householdId,
            medicationId: medication.id,
            frequency: draft.frequency,
            intervalHours: draft.intervalHours,
            timesOfDay: draft.timesOfDay,
            startDate: draft.startDate,
            endDate: draft.endDate,
            timeZoneIdentifier: TimeZone.current.identifier,
            createdAt: Date()
        )

        return (medication, schedule)
    }

    func updateMedication(medication: Medication, schedule: MedicationSchedule) async throws {}
    func deleteMedication(medicationId: UUID) async throws {}

    func logMedication(
        householdId: UUID,
        medication: Medication,
        status: MedicationLogStatus,
        loggedBy: UUID,
        at: Date
    ) async throws -> MedicationLog {
        MedicationLog(
            id: UUID(),
            householdId: householdId,
            medicationId: medication.id,
            familyMemberId: medication.familyMemberId,
            status: status,
            takenAt: at,
            loggedBy: loggedBy,
            createdAt: Date()
        )
    }
}

private final class PreviewTaskService: TaskServicing {
    func fetchTasks(householdId: UUID) async throws -> [TaskItem] {
        [
            TaskItem(
                id: UUID(),
                householdId: householdId,
                title: "Order school supplies",
                notes: "Check discount code",
                dueAt: Date().addingTimeInterval(86_400),
                assigneeMemberId: nil,
                status: .todo,
                createdBy: UUID(),
                createdAt: Date(),
                updatedAt: Date()
            )
        ]
    }

    func createTask(householdId: UUID, createdBy: UUID, draft: TaskDraft) async throws -> TaskItem {
        TaskItem(
            id: UUID(),
            householdId: householdId,
            title: draft.title,
            notes: draft.notes,
            dueAt: draft.dueAt,
            assigneeMemberId: draft.assigneeMemberId,
            status: draft.status,
            createdBy: createdBy,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    func updateTask(_ task: TaskItem) async throws {}
    func deleteTask(id: UUID) async throws {}
}
