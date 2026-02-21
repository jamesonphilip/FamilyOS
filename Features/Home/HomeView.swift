import SwiftUI

struct HomeView: View {
    @StateObject var viewModel: HomeViewModel
    @State private var showQuickEvent = false
    @State private var showQuickTask = false
    @State private var showQuickMemory = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    sectionCard(title: "Today’s Events", icon: "calendar") {
                        if viewModel.todaysEvents.isEmpty {
                            emptyState("No events today")
                        } else {
                            ForEach(viewModel.todaysEvents) { event in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(event.title).font(.headline)
                                        Text(event.startAt.formattedDayMonthTime())
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }

                    sectionCard(title: "Upcoming Meds", icon: "pills.fill") {
                        if viewModel.upcomingMedications.isEmpty {
                            emptyState("No active reminders")
                        } else {
                            ForEach(viewModel.upcomingMedications) { item in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text("\(item.memberName): \(item.medication.name)")
                                            .font(.headline)
                                        Text("Next dose \(item.nextDoseAt.formattedDayMonthTime())")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }

                    sectionCard(title: "Due Tasks", icon: "checklist") {
                        if viewModel.dueTasks.isEmpty {
                            emptyState("No urgent tasks")
                        } else {
                            ForEach(viewModel.dueTasks.prefix(6)) { task in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(task.title).font(.headline)
                                        if let due = task.dueAt {
                                            Text("Due \(due.formattedDayMonthTime())")
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Text(task.status.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)
                                        .font(.caption)
                                        .padding(6)
                                        .background(.quaternary, in: Capsule())
                                }
                                .padding(.vertical, 6)
                            }
                        }
                    }

                    sectionCard(title: "Recent Memories", icon: "book.closed.fill") {
                        if viewModel.recentEntries.isEmpty {
                            emptyState("Start your first family memory")
                        } else {
                            ForEach(viewModel.recentEntries.prefix(4)) { entry in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.note.isEmpty ? "Photo memory" : entry.note)
                                        .font(.body)
                                    Text(entry.entryAt.formattedDayMonthTime())
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Home")
            .refreshable {
                await viewModel.load()
            }
            .overlay(alignment: .bottomTrailing) {
                quickAddButtons
            }
            .sheet(isPresented: $showQuickEvent) {
                quickAddSheet(
                    title: "Quick Event",
                    placeholder: "Event title",
                    text: $viewModel.quickAddTitle,
                    saveTitle: "Add Event",
                    saveAction: {
                        await viewModel.quickAddEvent()
                        showQuickEvent = false
                    },
                    includeDate: true
                )
            }
            .sheet(isPresented: $showQuickTask) {
                quickAddSheet(
                    title: "Quick Task",
                    placeholder: "Task title",
                    text: $viewModel.quickAddTitle,
                    saveTitle: "Add Task",
                    saveAction: {
                        await viewModel.quickAddTask()
                        showQuickTask = false
                    },
                    includeDate: true
                )
            }
            .sheet(isPresented: $showQuickMemory) {
                quickAddSheet(
                    title: "Quick Memory",
                    placeholder: "What happened?",
                    text: $viewModel.quickAddNote,
                    saveTitle: "Add Memory",
                    saveAction: {
                        await viewModel.quickAddMemory()
                        showQuickMemory = false
                    },
                    includeDate: true
                )
            }
            .task {
                await viewModel.load()
            }
            .alert(
                "Couldn’t load dashboard",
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

    private var quickAddButtons: some View {
        VStack(spacing: 12) {
            quickAddBadge("New Event", icon: "calendar.badge.plus") {
                viewModel.quickAddTitle = ""
                viewModel.quickAddDate = Date()
                showQuickEvent = true
            }
            quickAddBadge("New Task", icon: "plus.square.on.square") {
                viewModel.quickAddTitle = ""
                viewModel.quickAddDate = Date().addingTimeInterval(60 * 60 * 3)
                showQuickTask = true
            }
            quickAddBadge("New Memory", icon: "photo.badge.plus") {
                viewModel.quickAddNote = ""
                viewModel.quickAddDate = Date()
                showQuickMemory = true
            }
        }
        .padding(20)
    }

    private func quickAddBadge(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
        }
    }

    private func sectionCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func emptyState(_ message: String) -> some View {
        Text(message)
            .foregroundStyle(.secondary)
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
    }

    private func quickAddSheet(
        title: String,
        placeholder: String,
        text: Binding<String>,
        saveTitle: String,
        saveAction: @escaping () async -> Void,
        includeDate: Bool
    ) -> some View {
        NavigationStack {
            Form {
                TextField(placeholder, text: text, axis: .vertical)
                if includeDate {
                    DatePicker("When", selection: $viewModel.quickAddDate)
                }
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(saveTitle) {
                        Task { await saveAction() }
                    }
                    .disabled(text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

#Preview {
    HomeView(
        viewModel: HomeViewModel(
            user: AuthenticatedUser(id: UUID(), email: "preview@familyos.app"),
            household: Household(
                id: UUID(),
                name: "Preview",
                inviteCode: "ABC12345",
                createdBy: UUID(),
                createdAt: Date()
            ),
            calendarService: PreviewFactory.container.calendarService,
            journalService: PreviewFactory.container.journalService,
            medicationService: PreviewFactory.container.medicationService,
            taskService: PreviewFactory.container.taskService,
            notificationService: PreviewFactory.container.notificationService
        )
    )
}
