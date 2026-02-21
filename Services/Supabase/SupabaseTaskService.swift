import Foundation

final class SupabaseTaskService: TaskServicing {
    private let provider: SupabaseClientProvider

    init(provider: SupabaseClientProvider) {
        self.provider = provider
    }

    func fetchTasks(householdId: UUID) async throws -> [TaskItem] {
        try await provider.client.database
            .from(SupabaseTable.tasks)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("due_at", ascending: true)
            .execute()
            .value
    }

    func createTask(householdId: UUID, createdBy: UUID, draft: TaskDraft) async throws -> TaskItem {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else {
            throw AppError.validation("Task title is required.")
        }

        struct TaskPayload: Encodable {
            let householdId: UUID
            let title: String
            let notes: String?
            let dueAt: Date?
            let assigneeMemberId: UUID?
            let status: TaskStatus
            let createdBy: UUID

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case title
                case notes
                case dueAt = "due_at"
                case assigneeMemberId = "assignee_member_id"
                case status
                case createdBy = "created_by"
            }
        }

        let rows: [TaskItem] = try await provider.client.database
            .from(SupabaseTable.tasks)
            .insert(
                values: [
                    TaskPayload(
                        householdId: householdId,
                        title: title,
                        notes: draft.notes.isEmpty ? nil : draft.notes,
                        dueAt: draft.dueAt,
                        assigneeMemberId: draft.assigneeMemberId,
                        status: draft.status,
                        createdBy: createdBy
                    )
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let task = rows.first else {
            throw AppError.network("Could not create task")
        }

        return task
    }

    func updateTask(_ task: TaskItem) async throws {
        struct TaskPatch: Encodable {
            let title: String
            let notes: String?
            let dueAt: Date?
            let assigneeMemberId: UUID?
            let status: TaskStatus

            enum CodingKeys: String, CodingKey {
                case title
                case notes
                case dueAt = "due_at"
                case assigneeMemberId = "assignee_member_id"
                case status
            }
        }

        try await provider.client.database
            .from(SupabaseTable.tasks)
            .update(
                values: TaskPatch(
                    title: task.title,
                    notes: task.notes,
                    dueAt: task.dueAt,
                    assigneeMemberId: task.assigneeMemberId,
                    status: task.status
                ),
                returning: .minimal
            )
            .eq("id", value: task.id.uuidString)
            .execute()
    }

    func deleteTask(id: UUID) async throws {
        try await provider.client.database
            .from(SupabaseTable.tasks)
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }
}
