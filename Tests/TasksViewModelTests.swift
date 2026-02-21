import XCTest
@testable import FamilyOS

@MainActor
final class TasksViewModelTests: XCTestCase {
    func testDueSoonFilterReturnsOnlyUpcomingOpenTasks() async {
        let user = AuthenticatedUser(id: UUID(), email: "caregiver@example.com")
        let household = Household(id: UUID(), name: "Home", inviteCode: "ABC", createdBy: user.id, createdAt: Date())

        let taskService = MockTaskService()
        taskService.tasks = [
            TaskItem(
                id: UUID(),
                householdId: household.id,
                title: "Due tomorrow",
                notes: nil,
                dueAt: Date().addingTimeInterval(60 * 60 * 24),
                assigneeMemberId: nil,
                status: .todo,
                createdBy: user.id,
                createdAt: Date(),
                updatedAt: Date()
            ),
            TaskItem(
                id: UUID(),
                householdId: household.id,
                title: "Done soon",
                notes: nil,
                dueAt: Date().addingTimeInterval(60 * 60 * 24),
                assigneeMemberId: nil,
                status: .done,
                createdBy: user.id,
                createdAt: Date(),
                updatedAt: Date()
            ),
            TaskItem(
                id: UUID(),
                householdId: household.id,
                title: "Far future",
                notes: nil,
                dueAt: Date().addingTimeInterval(60 * 60 * 24 * 10),
                assigneeMemberId: nil,
                status: .todo,
                createdBy: user.id,
                createdAt: Date(),
                updatedAt: Date()
            )
        ]

        let meds = MockMedicationService()
        let notifications = MockNotificationService()

        let viewModel = TasksViewModel(
            user: user,
            household: household,
            taskService: taskService,
            medicationService: meds,
            notificationService: notifications
        )

        await viewModel.load()
        viewModel.filter = .dueSoon

        XCTAssertEqual(viewModel.filteredTasks.count, 1)
        XCTAssertEqual(viewModel.filteredTasks.first?.title, "Due tomorrow")
    }

    func testSavingTaskSchedulesReminder() async {
        let user = AuthenticatedUser(id: UUID(), email: "caregiver@example.com")
        let household = Household(id: UUID(), name: "Home", inviteCode: "ABC", createdBy: user.id, createdAt: Date())

        let taskService = MockTaskService()
        let meds = MockMedicationService()
        let notifications = MockNotificationService()

        let viewModel = TasksViewModel(
            user: user,
            household: household,
            taskService: taskService,
            medicationService: meds,
            notificationService: notifications
        )

        viewModel.taskDraft.title = "Pack school lunch"
        viewModel.taskDraft.dueAt = Date().addingTimeInterval(60 * 60 * 3)

        await viewModel.saveTask()

        XCTAssertEqual(notifications.taskSchedules.count, 1)
        XCTAssertEqual(taskService.tasks.count, 1)
        XCTAssertNil(viewModel.errorMessage)
    }
}
