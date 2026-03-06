import XCTest
@testable import FamilyOS

@MainActor
final class TasksSearchTests: XCTestCase {

    private func makeViewModel(tasks: [TaskItem] = []) -> TasksViewModel {
        let user = AuthenticatedUser(id: UUID(), email: "user@example.com")
        let household = Household(
            id: UUID(), name: "Home", inviteCode: "ABC",
            createdBy: user.id, createdAt: Date()
        )
        let service = MockTaskService()
        service.tasks = tasks
        return TasksViewModel(
            user: user,
            household: household,
            taskService: service,
            medicationService: MockMedicationService(),
            notificationService: MockNotificationService()
        )
    }

    func testSearchByTitle() async {
        let vm = makeViewModel(tasks: [
            TaskItem(id: UUID(), householdId: UUID(), title: "Fix the garage door",
                     notes: nil, dueAt: nil, assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
            TaskItem(id: UUID(), householdId: UUID(), title: "Buy groceries",
                     notes: nil, dueAt: nil, assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
        ])
        await vm.load()

        vm.searchText = "garage"
        XCTAssertEqual(vm.filteredTasks.count, 1)
        XCTAssertEqual(vm.filteredTasks.first?.title, "Fix the garage door")
    }

    func testSearchByNotes() async {
        let vm = makeViewModel(tasks: [
            TaskItem(id: UUID(), householdId: UUID(), title: "Weekend task",
                     notes: "Remember to check the basement", dueAt: nil,
                     assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
            TaskItem(id: UUID(), householdId: UUID(), title: "Other task",
                     notes: nil, dueAt: nil, assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
        ])
        await vm.load()

        vm.searchText = "basement"
        XCTAssertEqual(vm.filteredTasks.count, 1)
    }

    func testEmptySearchReturnsAll() async {
        let vm = makeViewModel(tasks: [
            TaskItem(id: UUID(), householdId: UUID(), title: "Task A",
                     notes: nil, dueAt: nil, assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
            TaskItem(id: UUID(), householdId: UUID(), title: "Task B",
                     notes: nil, dueAt: nil, assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
        ])
        await vm.load()

        vm.searchText = ""
        XCTAssertEqual(vm.filteredTasks.count, 2)
    }

    func testSearchCombinesWithFilter() async {
        let vm = makeViewModel(tasks: [
            TaskItem(id: UUID(), householdId: UUID(), title: "Clean kitchen",
                     notes: nil,
                     dueAt: Date().addingTimeInterval(60 * 60 * 24), // tomorrow
                     assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
            TaskItem(id: UUID(), householdId: UUID(), title: "Clean bathroom",
                     notes: nil,
                     dueAt: Date().addingTimeInterval(60 * 60 * 24 * 10), // far future
                     assigneeMemberId: nil, status: .todo,
                     createdBy: UUID(), createdAt: Date(), updatedAt: Date()),
        ])
        await vm.load()

        vm.filter = .dueSoon
        vm.searchText = "clean"
        // Only "Clean kitchen" is due soon AND matches search
        XCTAssertEqual(vm.filteredTasks.count, 1)
        XCTAssertEqual(vm.filteredTasks.first?.title, "Clean kitchen")
    }
}
