import BackgroundTasks
import Foundation

/// Registers and handles BGAppRefreshTask so that medication and task
/// reminder notifications are reconciled with the server even after an
/// app restart or when running in the background.
///
/// ## Setup
/// 1. Add `BGTaskSchedulerPermittedIdentifiers` to Info.plist with value
///    `com.familyos.backgroundSync`.
/// 2. Call `BackgroundSyncService.register()` during app launch (before
///    the first `await`), then `schedule()` right after.
/// 3. The system calls `handleSync` when it decides to grant the refresh.
///
/// ## Thread safety
/// `handleSync` is called on a background thread; it dispatches all
/// service calls via `Task { @MainActor in … }` so that ViewModels are
/// touched only on the main actor.
@MainActor
final class BackgroundSyncService {
    static let taskIdentifier = "com.familyos.backgroundSync"

    private let medicationService: MedicationServicing
    private let notificationService: NotificationServicing
    private let taskService: TaskServicing
    private let householdId: UUID
    private let userId: UUID

    init(
        medicationService: MedicationServicing,
        notificationService: NotificationServicing,
        taskService: TaskServicing,
        householdId: UUID,
        userId: UUID
    ) {
        self.medicationService = medicationService
        self.notificationService = notificationService
        self.taskService = taskService
        self.householdId = householdId
        self.userId = userId
    }

    // MARK: - Registration (call once at app launch, before any await)

    /// Register the background task handler. Must be called synchronously
    /// during application launch before the app enters the event loop.
    static func register(handler: @escaping (BGTask) -> Void) {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: taskIdentifier,
            using: nil,
            launchHandler: handler
        )
    }

    // MARK: - Scheduling

    /// Schedule the next background refresh. Call after each successful
    /// sync and on app foreground.
    func schedule() {
        let request = BGAppRefreshTaskRequest(identifier: Self.taskIdentifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 min minimum
        try? BGTaskScheduler.shared.submit(request)
    }

    // MARK: - Sync logic

    /// Re-schedules all local notifications from the current server state.
    /// Safe to call multiple times; duplicate notifications are replaced.
    func performSync() async {
        async let medsTask = medicationService.fetchMedications(householdId: householdId)
        async let schedulesTask = medicationService.fetchSchedules(householdId: householdId)
        async let membersTask = medicationService.fetchFamilyMembers(householdId: householdId)
        async let tasksTask = taskService.fetchTasks(householdId: householdId)

        guard
            let medications = try? await medsTask,
            let schedules = try? await schedulesTask,
            let members = try? await membersTask,
            let tasks = try? await tasksTask
        else { return }

        let memberLookup = Dictionary(uniqueKeysWithValues: members.map { ($0.id, $0) })
        let schedLookup = Dictionary(uniqueKeysWithValues: schedules.map { ($0.medicationId, $0) })

        for medication in medications {
            guard let schedule = schedLookup[medication.id] else { continue }
            let memberName = memberLookup[medication.familyMemberId]?.name ?? "Unknown"
            try? await notificationService.scheduleMedicationReminder(
                medication: medication,
                schedule: schedule,
                memberName: memberName
            )
        }

        for task in tasks where task.status != .done {
            try? await notificationService.scheduleTaskReminder(
                task: task,
                assigneeName: memberLookup[task.assigneeMemberId ?? UUID()]?.name
            )
        }
    }
}
