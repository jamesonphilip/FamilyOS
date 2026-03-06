import Foundation
import UIKit
@testable import FamilyOS

final class MockAuthService: AuthServicing {
    var restoreUser: AuthenticatedUser?
    var signInUser: AuthenticatedUser?
    var signUpUser: AuthenticatedUser?
    var shouldThrow = false

    func restoreSession() async throws -> AuthenticatedUser? {
        if shouldThrow { throw AppError.unauthorized }
        return restoreUser
    }

    func signIn(email: String, password: String) async throws -> AuthenticatedUser {
        if shouldThrow { throw AppError.network("Sign in failed") }
        if let signInUser { return signInUser }
        throw AppError.notFound("No mock user")
    }

    func signUp(email: String, password: String, fullName: String) async throws -> AuthenticatedUser {
        if shouldThrow { throw AppError.network("Sign up failed") }
        if let signUpUser { return signUpUser }
        throw AppError.notFound("No mock user")
    }

    func resetPassword(email: String) async throws {
        if shouldThrow { throw AppError.network("Reset failed") }
    }

    func signOut() async throws {
        if shouldThrow { throw AppError.network("Sign out failed") }
    }

    func currentUser() async throws -> AuthenticatedUser? {
        restoreUser
    }
}

final class MockHouseholdService: HouseholdServicing {
    var household: Household?

    func fetchCurrentHousehold(for userId: UUID) async throws -> Household? {
        household
    }

    func createHousehold(name: String, for userId: UUID) async throws -> Household {
        Household(
            id: UUID(),
            name: name,
            inviteCode: "TEST1234",
            createdBy: userId,
            createdAt: Date()
        )
    }

    func joinHousehold(inviteCode: String, userId: UUID) async throws -> Household {
        Household(
            id: UUID(),
            name: "Joined",
            inviteCode: inviteCode,
            createdBy: UUID(),
            createdAt: Date()
        )
    }

    func fetchInvites(householdId: UUID) async throws -> [Invite] { [] }

    func createInvite(householdId: UUID, email: String?, role: MembershipRole, createdBy: UUID) async throws -> Invite {
        Invite(
            id: UUID(),
            householdId: householdId,
            email: email,
            inviteCode: "INV12345",
            role: role,
            status: .pending,
            createdBy: createdBy,
            acceptedBy: nil,
            acceptedAt: nil,
            expiresAt: Date().addingTimeInterval(86400),
            createdAt: Date()
        )
    }

    func revokeInvite(inviteId: UUID) async throws {}
}

final class MockTaskService: TaskServicing {
    var tasks: [TaskItem] = []

    func fetchTasks(householdId: UUID) async throws -> [TaskItem] {
        tasks
    }

    func createTask(householdId: UUID, createdBy: UUID, draft: TaskDraft) async throws -> TaskItem {
        let task = TaskItem(
            id: UUID(),
            householdId: householdId,
            title: draft.title,
            notes: draft.notes.isEmpty ? nil : draft.notes,
            dueAt: draft.dueAt,
            assigneeMemberId: draft.assigneeMemberId,
            status: draft.status,
            createdBy: createdBy,
            createdAt: Date(),
            updatedAt: Date()
        )
        tasks.append(task)
        return task
    }

    func updateTask(_ task: TaskItem) async throws {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index] = task
        }
    }

    func deleteTask(id: UUID) async throws {
        tasks.removeAll { $0.id == id }
    }
}

final class MockMedicationService: MedicationServicing {
    var familyMembers: [FamilyMember] = []
    var medications: [Medication] = []
    var schedules: [MedicationSchedule] = []
    var logs: [MedicationLog] = []

    func fetchFamilyMembers(householdId: UUID) async throws -> [FamilyMember] {
        familyMembers
    }

    func createFamilyMember(householdId: UUID, createdBy: UUID, draft: FamilyMemberDraft) async throws -> FamilyMember {
        let member = FamilyMember(
            id: UUID(),
            householdId: householdId,
            name: draft.name,
            avatarURL: draft.avatarURL,
            createdBy: createdBy,
            createdAt: Date()
        )
        familyMembers.append(member)
        return member
    }

    func fetchMedications(householdId: UUID) async throws -> [Medication] {
        medications
    }

    func fetchSchedules(householdId: UUID) async throws -> [MedicationSchedule] {
        schedules
    }

    func fetchLogs(householdId: UUID, since: Date) async throws -> [MedicationLog] {
        logs
    }

    func createMedication(householdId: UUID, createdBy: UUID, draft: MedicationDraft) async throws -> (Medication, MedicationSchedule) {
        let med = Medication(
            id: UUID(),
            householdId: householdId,
            familyMemberId: draft.familyMemberId ?? UUID(),
            name: draft.name,
            dosage: draft.dosage,
            instructions: draft.instructions,
            createdBy: createdBy,
            createdAt: Date()
        )

        let schedule = MedicationSchedule(
            id: UUID(),
            householdId: householdId,
            medicationId: med.id,
            frequency: draft.frequency,
            intervalHours: draft.frequency == .interval ? draft.intervalHours : nil,
            timesOfDay: draft.frequency == .interval ? [] : draft.timesOfDay,
            startDate: draft.startDate,
            endDate: draft.endDate,
            timeZoneIdentifier: TimeZone.current.identifier,
            createdAt: Date()
        )

        medications.append(med)
        schedules.append(schedule)
        return (med, schedule)
    }

    func updateMedication(medication: Medication, schedule: MedicationSchedule) async throws {
        if let i = medications.firstIndex(where: { $0.id == medication.id }) {
            medications[i] = medication
        }
        if let i = schedules.firstIndex(where: { $0.id == schedule.id }) {
            schedules[i] = schedule
        }
    }

    func deleteMedication(medicationId: UUID) async throws {
        medications.removeAll { $0.id == medicationId }
        schedules.removeAll { $0.medicationId == medicationId }
    }

    func logMedication(
        householdId: UUID,
        medication: Medication,
        status: MedicationLogStatus,
        loggedBy: UUID,
        at: Date
    ) async throws -> MedicationLog {
        let log = MedicationLog(
            id: UUID(),
            householdId: householdId,
            medicationId: medication.id,
            familyMemberId: medication.familyMemberId,
            status: status,
            takenAt: at,
            loggedBy: loggedBy,
            createdAt: Date()
        )
        logs.append(log)
        return log
    }
}

final class MockCalendarService: CalendarServicing {
    func fetchEvents(householdId: UUID, from: Date, to: Date) async throws -> [CalendarEvent] { [] }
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

final class MockJournalService: JournalServicing {
    var entries: [JournalEntry] = []

    func fetchEntries(householdId: UUID, limit: Int, offset: Int) async throws -> [JournalEntry] {
        Array(entries.dropFirst(offset).prefix(limit))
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
        UIImage()
    }
}

final class MockNotificationService: NotificationServicing {
    var authorizationGranted = true
    var medicationSchedules: [UUID] = []
    var taskSchedules: [UUID] = []
    var canceledMedicationIds: [UUID] = []
    var canceledTaskIds: [UUID] = []
    var feed: [NotificationItem] = []

    func requestAuthorization() async throws -> Bool { authorizationGranted }
    func authorizationStatus() async -> Bool { authorizationGranted }

    func scheduleMedicationReminder(medication: Medication, schedule: MedicationSchedule, memberName: String) async throws {
        guard authorizationGranted else { throw AppError.notificationsDisabled }
        medicationSchedules.append(medication.id)
    }

    func scheduleTaskReminder(task: TaskItem, assigneeName: String?) async throws {
        guard authorizationGranted else { throw AppError.notificationsDisabled }
        taskSchedules.append(task.id)
    }

    func cancelMedicationReminders(medicationId: UUID) async {
        canceledMedicationIds.append(medicationId)
    }

    func cancelTaskReminder(taskId: UUID) async {
        canceledTaskIds.append(taskId)
    }

    func appendInAppNotification(title: String, body: String, relatedType: String, relatedId: String?) async {
        feed.append(
            NotificationItem(
                id: UUID(),
                title: title,
                body: body,
                createdAt: Date(),
                relatedType: relatedType,
                relatedId: relatedId
            )
        )
    }

    func recentInAppNotifications(limit: Int) async -> [NotificationItem] {
        Array(feed.prefix(limit))
    }
}
