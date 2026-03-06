import Foundation

struct MedicationDisplayItem: Identifiable {
    let medication: Medication
    let schedule: MedicationSchedule?
    let member: FamilyMember?
    let lastLog: MedicationLog?

    var id: UUID { medication.id }
}

@MainActor
final class MedsViewModel: ObservableObject {
    @Published var familyMembers: [FamilyMember] = []
    @Published var medications: [Medication] = []
    @Published var schedules: [MedicationSchedule] = []
    @Published var logs: [MedicationLog] = []

    @Published var selectedMemberId: UUID?
    @Published var searchText = ""

    @Published var showMedicationEditor = false
    @Published var showFamilyMemberEditor = false
    @Published var medicationDraft = MedicationDraft()
    @Published var familyMemberDraft = FamilyMemberDraft()
    @Published var editingMedicationId: UUID?

    @Published var isLoading = false
    @Published var errorMessage: String?

    let user: AuthenticatedUser
    let household: Household

    private let medicationService: MedicationServicing
    private let notificationService: NotificationServicing

    init(
        user: AuthenticatedUser,
        household: Household,
        medicationService: MedicationServicing,
        notificationService: NotificationServicing
    ) {
        self.user = user
        self.household = household
        self.medicationService = medicationService
        self.notificationService = notificationService
    }

    var displayItems: [MedicationDisplayItem] {
        let memberLookup = Dictionary(uniqueKeysWithValues: familyMembers.map { ($0.id, $0) })

        var filtered = medications.filter { med in
            if let selectedMemberId {
                return med.familyMemberId == selectedMemberId
            }
            return true
        }

        if !searchText.isEmpty {
            let query = searchText.lowercased()
            filtered = filtered.filter { med in
                med.name.lowercased().contains(query) ||
                med.dosage.lowercased().contains(query) ||
                (memberLookup[med.familyMemberId]?.name.lowercased().contains(query) ?? false)
            }
        }

        return filtered.map { medication in
            MedicationDisplayItem(
                medication: medication,
                schedule: schedules.first(where: { $0.medicationId == medication.id }),
                member: memberLookup[medication.familyMemberId],
                lastLog: logs.first(where: { $0.medicationId == medication.id })
            )
        }
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            async let membersTask = medicationService.fetchFamilyMembers(householdId: household.id)
            async let medsTask = medicationService.fetchMedications(householdId: household.id)
            async let schedulesTask = medicationService.fetchSchedules(householdId: household.id)
            async let logsTask = medicationService.fetchLogs(
                householdId: household.id,
                since: Date().addingTimeInterval(-60 * 60 * 24 * 14)
            )

            familyMembers = try await membersTask
            medications = try await medsTask
            schedules = try await schedulesTask
            logs = try await logsTask

            if selectedMemberId == nil {
                selectedMemberId = familyMembers.first?.id
            }
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func beginAddFamilyMember() {
        familyMemberDraft = FamilyMemberDraft()
        showFamilyMemberEditor = true
    }

    func saveFamilyMember() async {
        do {
            let member = try await medicationService.createFamilyMember(
                householdId: household.id,
                createdBy: user.id,
                draft: familyMemberDraft
            )
            familyMembers.append(member)
            selectedMemberId = member.id
            showFamilyMemberEditor = false
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func beginAddMedication() {
        editingMedicationId = nil
        medicationDraft = MedicationDraft()
        medicationDraft.familyMemberId = selectedMemberId ?? familyMembers.first?.id
        showMedicationEditor = true
    }

    func beginEditMedication(_ item: MedicationDisplayItem) {
        editingMedicationId = item.medication.id
        medicationDraft.familyMemberId = item.medication.familyMemberId
        medicationDraft.name = item.medication.name
        medicationDraft.dosage = item.medication.dosage
        medicationDraft.instructions = item.medication.instructions
        medicationDraft.frequency = item.schedule?.frequency ?? .daily
        medicationDraft.intervalHours = item.schedule?.intervalHours ?? 8
        medicationDraft.timesOfDay = item.schedule?.timesOfDay ?? ["08:00"]
        medicationDraft.startDate = item.schedule?.startDate ?? Date()
        medicationDraft.endDate = item.schedule?.endDate
        showMedicationEditor = true
    }

    func saveMedication() async {
        do {
            if let editingMedicationId,
               var medication = medications.first(where: { $0.id == editingMedicationId }),
               var schedule = schedules.first(where: { $0.medicationId == editingMedicationId }) {
                medication.name = medicationDraft.name
                medication.dosage = medicationDraft.dosage
                medication.instructions = medicationDraft.instructions

                if let familyMemberId = medicationDraft.familyMemberId {
                    medication = Medication(
                        id: medication.id,
                        householdId: medication.householdId,
                        familyMemberId: familyMemberId,
                        name: medication.name,
                        dosage: medication.dosage,
                        instructions: medication.instructions,
                        createdBy: medication.createdBy,
                        createdAt: medication.createdAt
                    )
                }

                schedule = MedicationSchedule(
                    id: schedule.id,
                    householdId: schedule.householdId,
                    medicationId: schedule.medicationId,
                    frequency: medicationDraft.frequency,
                    intervalHours: medicationDraft.frequency == .interval ? medicationDraft.intervalHours : nil,
                    timesOfDay: medicationDraft.frequency == .interval ? [] : medicationDraft.timesOfDay,
                    startDate: medicationDraft.startDate,
                    endDate: medicationDraft.endDate,
                    timeZoneIdentifier: TimeZone.current.identifier,
                    createdAt: schedule.createdAt
                )

                try await medicationService.updateMedication(medication: medication, schedule: schedule)
                await scheduleReminder(for: medication, schedule: schedule)
            } else {
                let (medication, schedule) = try await medicationService.createMedication(
                    householdId: household.id,
                    createdBy: user.id,
                    draft: medicationDraft
                )
                medications.insert(medication, at: 0)
                schedules.insert(schedule, at: 0)
                await scheduleReminder(for: medication, schedule: schedule)
            }

            showMedicationEditor = false
            await load()
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func deleteMedication(_ item: MedicationDisplayItem) async {
        do {
            try await medicationService.deleteMedication(medicationId: item.medication.id)
            medications.removeAll { $0.id == item.medication.id }
            schedules.removeAll { $0.medicationId == item.medication.id }
            await notificationService.cancelMedicationReminders(medicationId: item.medication.id)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func mark(_ status: MedicationLogStatus, for item: MedicationDisplayItem) async {
        do {
            let log = try await medicationService.logMedication(
                householdId: household.id,
                medication: item.medication,
                status: status,
                loggedBy: user.id,
                at: Date()
            )
            logs.insert(log, at: 0)

            if let schedule = item.schedule {
                await scheduleReminder(for: item.medication, schedule: schedule)
            }

            await notificationService.appendInAppNotification(
                title: "Medication updated",
                body: "\(item.medication.name) marked \(status.rawValue)",
                relatedType: "medication",
                relatedId: item.medication.id.uuidString
            )
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func memberName(for memberId: UUID?) -> String {
        guard let memberId else { return "Unassigned" }
        return familyMembers.first(where: { $0.id == memberId })?.name ?? "Unknown"
    }

    private func scheduleReminder(for medication: Medication, schedule: MedicationSchedule) async {
        let memberName = memberName(for: medication.familyMemberId)

        do {
            try await notificationService.scheduleMedicationReminder(
                medication: medication,
                schedule: schedule,
                memberName: memberName
            )
        } catch {
            if AppError.from(error) == .notificationsDisabled {
                await notificationService.appendInAppNotification(
                    title: "Reminder not scheduled",
                    body: "Enable notifications to receive medication reminders.",
                    relatedType: "settings",
                    relatedId: nil
                )
            }
        }
    }
}
