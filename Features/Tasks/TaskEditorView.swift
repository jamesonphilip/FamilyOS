import SwiftUI

struct TaskEditorView: View {
    @ObservedObject var viewModel: TasksViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("Title", text: $viewModel.taskDraft.title)
                    TextField("Notes", text: $viewModel.taskDraft.notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Assignment") {
                    Picker("Assignee", selection: $viewModel.taskDraft.assigneeMemberId) {
                        Text("Unassigned").tag(Optional<UUID>.none)
                        ForEach(viewModel.familyMembers) { member in
                            Text(member.name).tag(Optional(member.id))
                        }
                    }

                    Toggle(
                        "Set Due Date",
                        isOn: Binding(
                            get: { viewModel.taskDraft.dueAt != nil },
                            set: { enabled in
                                viewModel.taskDraft.dueAt = enabled ? Date().addingTimeInterval(60 * 60 * 24) : nil
                            }
                        )
                    )

                    if viewModel.taskDraft.dueAt != nil {
                        DatePicker(
                            "Due",
                            selection: Binding(
                                get: { viewModel.taskDraft.dueAt ?? Date() },
                                set: { viewModel.taskDraft.dueAt = $0 }
                            )
                        )
                    }

                    Picker("Status", selection: $viewModel.taskDraft.status) {
                        Text("To Do").tag(TaskStatus.todo)
                        Text("In Progress").tag(TaskStatus.inProgress)
                        Text("Done").tag(TaskStatus.done)
                    }
                }
            }
            .navigationTitle(viewModel.editingTaskId == nil ? "New Task" : "Edit Task")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task {
                            await viewModel.saveTask()
                            if viewModel.errorMessage == nil {
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.taskDraft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
