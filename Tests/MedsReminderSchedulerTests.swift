import XCTest
@testable import FamilyOS

@MainActor
final class MedsReminderSchedulerTests: XCTestCase {
    func testCreatingMedicationSchedulesReminder() async {
        let user = AuthenticatedUser(id: UUID(), email: "parent@example.com")
        let household = Household(id: UUID(), name: "Home", inviteCode: "AAA", createdBy: user.id, createdAt: Date())

        let meds = MockMedicationService()
        let member = FamilyMember(
            id: UUID(),
            householdId: household.id,
            name: "Jamie",
            avatarURL: nil,
            createdBy: user.id,
            createdAt: Date()
        )
        meds.familyMembers = [member]

        let notifications = MockNotificationService()

        let viewModel = MedsViewModel(
            user: user,
            household: household,
            medicationService: meds,
            notificationService: notifications
        )

        await viewModel.load()
        viewModel.medicationDraft.familyMemberId = member.id
        viewModel.medicationDraft.name = "Cetirizine"
        viewModel.medicationDraft.dosage = "5ml"
        viewModel.medicationDraft.instructions = "After dinner"
        viewModel.medicationDraft.frequency = .daily
        viewModel.medicationDraft.timesOfDay = ["19:00"]

        await viewModel.saveMedication()

        XCTAssertEqual(notifications.medicationSchedules.count, 1)
        XCTAssertEqual(meds.medications.count, 1)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testMarkTakenLogsMedicationAndReschedules() async {
        let user = AuthenticatedUser(id: UUID(), email: "parent@example.com")
        let household = Household(id: UUID(), name: "Home", inviteCode: "AAA", createdBy: user.id, createdAt: Date())

        let meds = MockMedicationService()
        let notifications = MockNotificationService()

        let member = FamilyMember(
            id: UUID(),
            householdId: household.id,
            name: "Riley",
            avatarURL: nil,
            createdBy: user.id,
            createdAt: Date()
        )
        meds.familyMembers = [member]

        let medication = Medication(
            id: UUID(),
            householdId: household.id,
            familyMemberId: member.id,
            name: "Ibuprofen",
            dosage: "200mg",
            instructions: "With food",
            createdBy: user.id,
            createdAt: Date()
        )
        meds.medications = [medication]

        let schedule = MedicationSchedule(
            id: UUID(),
            householdId: household.id,
            medicationId: medication.id,
            frequency: .interval,
            intervalHours: 6,
            timesOfDay: [],
            startDate: Date(),
            endDate: nil,
            timeZoneIdentifier: TimeZone.current.identifier,
            createdAt: Date()
        )
        meds.schedules = [schedule]

        let viewModel = MedsViewModel(
            user: user,
            household: household,
            medicationService: meds,
            notificationService: notifications
        )

        await viewModel.load()

        guard let item = viewModel.displayItems.first else {
            XCTFail("Expected display item")
            return
        }

        await viewModel.mark(.taken, for: item)

        XCTAssertEqual(meds.logs.count, 1)
        XCTAssertEqual(notifications.medicationSchedules.count, 1)
    }
}
