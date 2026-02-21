import Foundation

protocol NotificationServicing {
    func requestAuthorization() async throws -> Bool
    func authorizationStatus() async -> Bool
    func scheduleMedicationReminder(medication: Medication, schedule: MedicationSchedule, memberName: String) async throws
    func scheduleTaskReminder(task: TaskItem, assigneeName: String?) async throws
    func cancelMedicationReminders(medicationId: UUID) async
    func cancelTaskReminder(taskId: UUID) async
    func appendInAppNotification(title: String, body: String, relatedType: String, relatedId: String?) async
    func recentInAppNotifications(limit: Int) async -> [NotificationItem]
}
