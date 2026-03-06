import SwiftUI

struct TasksView: View {
    @StateObject var viewModel: TasksViewModel

    var body: some View {
        NavigationStack {
            VStack {
                Picker("Filter", selection: $viewModel.filter) {
                    ForEach(TasksViewModel.Filter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if viewModel.filteredTasks.isEmpty {
                    ContentUnavailableView(
                        "No tasks",
                        systemImage: "checkmark.circle",
                        description: Text("Tap + to add a household task.")
                    )
                } else {
                    List {
                        ForEach(viewModel.filteredTasks) { task in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(task.title)
                                        .font(.headline)
                                    Spacer()
                                    Menu {
                                        Button("To Do") { Task { await viewModel.setStatus(.todo, for: task) } }
                                        Button("In Progress") { Task { await viewModel.setStatus(.inProgress, for: task) } }
                                        Button("Done") { Task { await viewModel.setStatus(.done, for: task) } }
                                    } label: {
                                        Text(task.status.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)
                                            .font(.caption)
                                            .padding(6)
                                            .background(.quaternary, in: Capsule())
                                    }
                                }

                                if let due = task.dueAt {
                                    Text("Due \(due.formattedDayMonthTime())")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }

                                Text("Assignee: \(viewModel.assigneeName(task))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                if let notes = task.notes, !notes.isEmpty {
                                    Text(notes)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                viewModel.beginEdit(task)
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    Task { await viewModel.delete(task) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Search tasks")
            .navigationTitle("Tasks")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.beginCreate()
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showEditor) {
                TaskEditorView(viewModel: viewModel)
            }
            .task {
                await viewModel.load()
            }
            .refreshable {
                await viewModel.load()
            }
            .alert(
                "Task Error",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { _ in viewModel.errorMessage = nil }
                ),
                actions: {
                    Button("OK", role: .cancel) {}
                },
                message: {
                    Text(viewModel.errorMessage ?? "")
                }
            )
        }
    }
}

#Preview {
    TasksView(
        viewModel: TasksViewModel(
            user: AuthenticatedUser(id: UUID(), email: "preview@familyos.app"),
            household: Household(
                id: UUID(),
                name: "Preview",
                inviteCode: "ABC",
                createdBy: UUID(),
                createdAt: Date()
            ),
            taskService: PreviewFactory.container.taskService,
            medicationService: PreviewFactory.container.medicationService,
            notificationService: PreviewFactory.container.notificationService
        )
    )
}
