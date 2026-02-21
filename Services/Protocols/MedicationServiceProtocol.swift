import Foundation

protocol MedicationServicing {
    func fetchFamilyMembers(householdId: UUID) async throws -> [FamilyMember]
    func createFamilyMember(householdId: UUID, createdBy: UUID, draft: FamilyMemberDraft) async throws -> FamilyMember

    func fetchMedications(householdId: UUID) async throws -> [Medication]
    func fetchSchedules(householdId: UUID) async throws -> [MedicationSchedule]
    func fetchLogs(householdId: UUID, since: Date) async throws -> [MedicationLog]

    func createMedication(householdId: UUID, createdBy: UUID, draft: MedicationDraft) async throws -> (Medication, MedicationSchedule)
    func updateMedication(medication: Medication, schedule: MedicationSchedule) async throws
    func deleteMedication(medicationId: UUID) async throws

    func logMedication(householdId: UUID, medication: Medication, status: MedicationLogStatus, loggedBy: UUID, at: Date) async throws -> MedicationLog
}
