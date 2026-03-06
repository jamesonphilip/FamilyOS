import Foundation

@MainActor
final class TasksViewModel: ObservableObject {
    enum Filter: String, CaseIterable, Identifiable {
        case all
        case dueSoon
        case assignedToMe

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: return "All"
            case .dueSoon: return "Due Soon"
            case .assignedToMe: return "Assigned to Me"
            }
        }
    }

    @Published var tasks: [TaskItem] = []
    @Published var familyMembers: [FamilyMember] = []
    @Published var filter: Filter = .all
    @Published var sortAscending = true
    @Published var searchText = ""

    @Published var showEditor = false
    @Published var taskDraft = TaskDraft()
    @Published var editingTaskId: UUID?

    @Published var isLoading = false
    @Published var errorMessage: String?

    let user: AuthenticatedUser
    let household: Household

    private let taskService: TaskServicing
    private let medicationService: MedicationServicing
    private let notificationService: NotificationServicing

    init(
        user: AuthenticatedUser,
        household: Household,
        taskService: TaskServicing,
        medicationService: MedicationServicing,
        notificationService: NotificationServicing
    ) {
        self.user = user
        self.household = household
        self.taskService = taskService
        self.medicationService = medicationService
        self.notificationService = notificationService
    }

    var filteredTasks: [TaskItem] {
        var result = tasks

        switch filter {
        case .all:
            break
        case .dueSoon:
            result = result.filter {
                guard let due = $0.dueAt else { return false }
                return due <= Date().addingTimeInterval(60 * 60 * 24 * 3) && $0.status != .done
            }
        case .assignedToMe:
            result = result.filter { $0.createdBy == user.id }
        }

        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.title.lowercased().contains(query) ||
                ($0.notes?.lowercased().contains(query) ?? false) ||
                assigneeName($0).lowercased().contains(query)
            }
        }

        return result.sorted {
            let lhs = $0.dueAt ?? .distantFuture
            let rhs = $1.dueAt ?? .distantFuture
            return sortAscending ? lhs < rhs : lhs > rhs
        }
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            async let tasksTask = taskService.fetchTasks(householdId: household.id)
            async let membersTask = medicationService.fetchFamilyMembers(householdId: household.id)
            tasks = try await tasksTask
            familyMembers = try await membersTask
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func beginCreate() {
        editingTaskId = nil
        taskDraft = TaskDraft()
        showEditor = true
    }

    func beginEdit(_ task: TaskItem) {
        editingTaskId = task.id
        taskDraft = TaskDraft(
            title: task.title,
            notes: task.notes ?? "",
            dueAt: task.dueAt,
            assigneeMemberId: task.assigneeMemberId,
            status: task.status
        )
        showEditor = true
    }

    func saveTask() async {
        do {
            if let editingTaskId,
               var existing = tasks.first(where: { $0.id == editingTaskId }) {
                existing.title = taskDraft.title
                existing.notes = taskDraft.notes.isEmpty ? nil : taskDraft.notes
                existing.dueAt = taskDraft.dueAt
                existing.assigneeMemberId = taskDraft.assigneeMemberId
                existing.status = taskDraft.status

                try await taskService.updateTask(existing)
                await syncReminder(for: existing)
            } else {
                let task = try await taskService.createTask(
                    householdId: household.id,
                    createdBy: user.id,
                    draft: taskDraft
                )
                tasks.insert(task, at: 0)
                await syncReminder(for: task)
                await notificationService.appendInAppNotification(
                    title: "Task added",
                    body: task.title,
                    relatedType: "task",
                    relatedId: task.id.uuidString
                )
            }

            showEditor = false
            await load()
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func setStatus(_ status: TaskStatus, for task: TaskItem) async {
        do {
            var updated = task
            updated.status = status
            try await taskService.updateTask(updated)
            if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
                tasks[idx] = updated
            }
            await syncReminder(for: updated)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func delete(_ task: TaskItem) async {
        do {
            try await taskService.deleteTask(id: task.id)
            tasks.removeAll { $0.id == task.id }
            await notificationService.cancelTaskReminder(taskId: task.id)
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func assigneeName(_ task: TaskItem) -> String {
        guard let assigneeId = task.assigneeMemberId else {
            return "Unassigned"
        }
        return familyMembers.first(where: { $0.id == assigneeId })?.name ?? "Unknown"
    }

    private func syncReminder(for task: TaskItem) async {
        if task.status == .done {
            await notificationService.cancelTaskReminder(taskId: task.id)
            return
        }

        do {
            try await notificationService.scheduleTaskReminder(
                task: task,
                assigneeName: assigneeName(task)
            )
        } catch {
            if AppError.from(error) == .notificationsDisabled {
                await notificationService.appendInAppNotification(
                    title: "Task reminder skipped",
                    body: "Enable notifications to receive due reminders.",
                    relatedType: "settings",
                    relatedId: nil
                )
            }
        }
    }
}
