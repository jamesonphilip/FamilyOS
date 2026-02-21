import Foundation

protocol TaskServicing {
    func fetchTasks(householdId: UUID) async throws -> [TaskItem]
    func createTask(householdId: UUID, createdBy: UUID, draft: TaskDraft) async throws -> TaskItem
    func updateTask(_ task: TaskItem) async throws
    func deleteTask(id: UUID) async throws
}
