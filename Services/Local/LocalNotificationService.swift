import Foundation
import UserNotifications

final class LocalNotificationService: NotificationServicing {
    private let center: UNUserNotificationCenter
    private let store: InAppNotificationStore

    init(
        center: UNUserNotificationCenter = .current(),
        store: InAppNotificationStore = InAppNotificationStore()
    ) {
        self.center = center
        self.store = store
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .badge, .sound])
    }

    func authorizationStatus() async -> Bool {
        await withCheckedContinuation { continuation in
            center.getNotificationSettings { settings in
                let authorized = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
                continuation.resume(returning: authorized)
            }
        }
    }

    func scheduleMedicationReminder(medication: Medication, schedule: MedicationSchedule, memberName: String) async throws {
        let authorized = await authorizationStatus()
        guard authorized else {
            throw AppError.notificationsDisabled
        }

        await cancelMedicationReminders(medicationId: medication.id)

        switch schedule.frequency {
        case .daily, .weekly:
            for (index, timeString) in schedule.timesOfDay.enumerated() {
                guard let time = Date.from(timeString: timeString) else { continue }
                var components = DateComponents()
                components.hour = time.hour
                components.minute = time.minute
                if schedule.frequency == .weekly {
                    components.weekday = Calendar.current.component(.weekday, from: schedule.startDate)
                }
                let trigger = UNCalendarNotificationTrigger(
                    dateMatching: components,
                    repeats: true
                )
                let content = medicationContent(medication: medication, memberName: memberName)
                let request = UNNotificationRequest(
                    identifier: medicationIdentifier(medication.id, index: index),
                    content: content,
                    trigger: trigger
                )
                try await center.add(request)
            }

        case .interval:
            guard let intervalHours = schedule.intervalHours else {
                throw AppError.validation("Interval schedule requires interval hours.")
            }
            let seconds = max(60, intervalHours * 3600)
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: TimeInterval(seconds),
                repeats: true
            )
            let content = medicationContent(medication: medication, memberName: memberName)
            let request = UNNotificationRequest(
                identifier: medicationIdentifier(medication.id, index: 0),
                content: content,
                trigger: trigger
            )
            try await center.add(request)
        }
    }

    func scheduleTaskReminder(task: TaskItem, assigneeName: String?) async throws {
        let authorized = await authorizationStatus()
        guard authorized else {
            throw AppError.notificationsDisabled
        }

        await cancelTaskReminder(taskId: task.id)

        guard let dueAt = task.dueAt else { return }
        let reminderDate = max(Date().addingTimeInterval(30), dueAt.addingTimeInterval(-60 * 60))
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(30, reminderDate.timeIntervalSinceNow),
            repeats: false
        )

        let content = UNMutableNotificationContent()
        content.title = "Task due soon"
        content.body = assigneeName == nil ?
            "\(task.title) is due at \(dueAt.formattedDayMonthTime())." :
            "\(task.title) for \(assigneeName ?? "") is due at \(dueAt.formattedDayMonthTime())."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: taskIdentifier(task.id),
            content: content,
            trigger: trigger
        )
        try await center.add(request)
    }

    func cancelMedicationReminders(medicationId: UUID) async {
        let prefix = "med-\(medicationId.uuidString)"
        let ids = await pendingIdentifiers(withPrefix: prefix)
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    func cancelTaskReminder(taskId: UUID) async {
        center.removePendingNotificationRequests(withIdentifiers: [taskIdentifier(taskId)])
    }

    func appendInAppNotification(title: String, body: String, relatedType: String, relatedId: String?) async {
        await store.append(title: title, body: body, relatedType: relatedType, relatedId: relatedId)
    }

    func recentInAppNotifications(limit: Int) async -> [NotificationItem] {
        await store.recent(limit: limit)
    }

    private func medicationContent(medication: Medication, memberName: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "Medication reminder"
        content.body = "\(memberName): \(medication.name) (\(medication.dosage))"
        content.sound = .default
        return content
    }

    private func medicationIdentifier(_ id: UUID, index: Int) -> String {
        "med-\(id.uuidString)-\(index)"
    }

    private func taskIdentifier(_ id: UUID) -> String {
        "task-\(id.uuidString)"
    }

    private func pendingIdentifiers(withPrefix prefix: String) async -> [String] {
        await withCheckedContinuation { continuation in
            center.getPendingNotificationRequests { requests in
                let ids = requests
                    .map { $0.identifier }
                    .filter { $0.hasPrefix(prefix) }
                continuation.resume(returning: ids)
            }
        }
    }
}
