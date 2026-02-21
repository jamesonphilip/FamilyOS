import Foundation

final class SupabaseMedicationService: MedicationServicing {
    private let provider: SupabaseClientProvider

    init(provider: SupabaseClientProvider) {
        self.provider = provider
    }

    func fetchFamilyMembers(householdId: UUID) async throws -> [FamilyMember] {
        try await provider.client.database
            .from(SupabaseTable.familyMembers)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("created_at", ascending: true)
            .execute()
            .value
    }

    func createFamilyMember(
        householdId: UUID,
        createdBy: UUID,
        draft: FamilyMemberDraft
    ) async throws -> FamilyMember {
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            throw AppError.validation("Family member name is required.")
        }

        struct FamilyMemberPayload: Encodable {
            let householdId: UUID
            let name: String
            let avatarURL: String?
            let createdBy: UUID

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case name
                case avatarURL = "avatar_url"
                case createdBy = "created_by"
            }
        }

        let rows: [FamilyMember] = try await provider.client.database
            .from(SupabaseTable.familyMembers)
            .insert(
                values: [
                    FamilyMemberPayload(
                        householdId: householdId,
                        name: name,
                        avatarURL: draft.avatarURL,
                        createdBy: createdBy
                    )
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let familyMember = rows.first else {
            throw AppError.network("Could not create family member.")
        }

        return familyMember
    }

    func fetchMedications(householdId: UUID) async throws -> [Medication] {
        try await provider.client.database
            .from(SupabaseTable.medications)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func fetchSchedules(householdId: UUID) async throws -> [MedicationSchedule] {
        try await provider.client.database
            .from(SupabaseTable.medicationSchedules)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
    }

    func fetchLogs(householdId: UUID, since: Date) async throws -> [MedicationLog] {
        try await provider.client.database
            .from(SupabaseTable.medicationLogs)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .gte("taken_at", value: ISO8601DateFormatter().string(from: since))
            .order("taken_at", ascending: false)
            .execute()
            .value
    }

    func createMedication(
        householdId: UUID,
        createdBy: UUID,
        draft: MedicationDraft
    ) async throws -> (Medication, MedicationSchedule) {
        guard let familyMemberId = draft.familyMemberId else {
            throw AppError.validation("Select a family member.")
        }

        let medName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !medName.isEmpty else {
            throw AppError.validation("Medication name is required.")
        }

        struct MedicationPayload: Encodable {
            let householdId: UUID
            let familyMemberId: UUID
            let name: String
            let dosage: String
            let instructions: String
            let createdBy: UUID

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case familyMemberId = "family_member_id"
                case name
                case dosage
                case instructions
                case createdBy = "created_by"
            }
        }

        let medicationRows: [Medication] = try await provider.client.database
            .from(SupabaseTable.medications)
            .insert(
                values: [
                    MedicationPayload(
                        householdId: householdId,
                        familyMemberId: familyMemberId,
                        name: medName,
                        dosage: draft.dosage,
                        instructions: draft.instructions,
                        createdBy: createdBy
                    )
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let medication = medicationRows.first else {
            throw AppError.network("Could not save medication.")
        }

        struct SchedulePayload: Encodable {
            let householdId: UUID
            let medicationId: UUID
            let frequency: MedicationFrequency
            let intervalHours: Int?
            let timesOfDay: [String]
            let startDate: Date
            let endDate: Date?
            let timeZoneIdentifier: String

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case medicationId = "medication_id"
                case frequency
                case intervalHours = "interval_hours"
                case timesOfDay = "times_of_day"
                case startDate = "start_date"
                case endDate = "end_date"
                case timeZoneIdentifier = "time_zone_identifier"
            }
        }

        let scheduleRows: [MedicationSchedule] = try await provider.client.database
            .from(SupabaseTable.medicationSchedules)
            .insert(
                values: [
                    SchedulePayload(
                        householdId: householdId,
                        medicationId: medication.id,
                        frequency: draft.frequency,
                        intervalHours: draft.frequency == .interval ? draft.intervalHours : nil,
                        timesOfDay: draft.frequency == .interval ? [] : draft.timesOfDay,
                        startDate: draft.startDate,
                        endDate: draft.endDate,
                        timeZoneIdentifier: TimeZone.current.identifier
                    )
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let schedule = scheduleRows.first else {
            throw AppError.network("Could not save medication schedule.")
        }

        return (medication, schedule)
    }

    func updateMedication(medication: Medication, schedule: MedicationSchedule) async throws {
        struct MedicationPatch: Encodable {
            let name: String
            let dosage: String
            let instructions: String
            let familyMemberId: UUID

            enum CodingKeys: String, CodingKey {
                case name
                case dosage
                case instructions
                case familyMemberId = "family_member_id"
            }
        }

        try await provider.client.database
            .from(SupabaseTable.medications)
            .update(
                values: MedicationPatch(
                    name: medication.name,
                    dosage: medication.dosage,
                    instructions: medication.instructions,
                    familyMemberId: medication.familyMemberId
                ),
                returning: .minimal
            )
            .eq("id", value: medication.id.uuidString)
            .execute()

        struct SchedulePatch: Encodable {
            let frequency: MedicationFrequency
            let intervalHours: Int?
            let timesOfDay: [String]
            let startDate: Date
            let endDate: Date?
            let timeZoneIdentifier: String

            enum CodingKeys: String, CodingKey {
                case frequency
                case intervalHours = "interval_hours"
                case timesOfDay = "times_of_day"
                case startDate = "start_date"
                case endDate = "end_date"
                case timeZoneIdentifier = "time_zone_identifier"
            }
        }

        try await provider.client.database
            .from(SupabaseTable.medicationSchedules)
            .update(
                values: SchedulePatch(
                    frequency: schedule.frequency,
                    intervalHours: schedule.frequency == .interval ? schedule.intervalHours : nil,
                    timesOfDay: schedule.frequency == .interval ? [] : schedule.timesOfDay,
                    startDate: schedule.startDate,
                    endDate: schedule.endDate,
                    timeZoneIdentifier: schedule.timeZoneIdentifier
                ),
                returning: .minimal
            )
            .eq("id", value: schedule.id.uuidString)
            .execute()
    }

    func deleteMedication(medicationId: UUID) async throws {
        try await provider.client.database
            .from(SupabaseTable.medications)
            .delete()
            .eq("id", value: medicationId.uuidString)
            .execute()
    }

    func logMedication(
        householdId: UUID,
        medication: Medication,
        status: MedicationLogStatus,
        loggedBy: UUID,
        at: Date
    ) async throws -> MedicationLog {
        struct LogPayload: Encodable {
            let householdId: UUID
            let medicationId: UUID
            let familyMemberId: UUID
            let status: MedicationLogStatus
            let takenAt: Date
            let loggedBy: UUID

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case medicationId = "medication_id"
                case familyMemberId = "family_member_id"
                case status
                case takenAt = "taken_at"
                case loggedBy = "logged_by"
            }
        }

        let rows: [MedicationLog] = try await provider.client.database
            .from(SupabaseTable.medicationLogs)
            .insert(
                values: [
                    LogPayload(
                        householdId: householdId,
                        medicationId: medication.id,
                        familyMemberId: medication.familyMemberId,
                        status: status,
                        takenAt: at,
                        loggedBy: loggedBy
                    )
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let log = rows.first else {
            throw AppError.network("Could not save medication log.")
        }

        return log
    }
}
