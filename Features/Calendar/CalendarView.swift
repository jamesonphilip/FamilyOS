import SwiftUI

struct CalendarScreen: View {
    @StateObject var viewModel: CalendarViewModel
    @State private var displayMode: Mode = .calendar

    enum Mode: String, CaseIterable, Identifiable {
        case calendar
        case list

        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Display", selection: $displayMode) {
                    Text("Calendar").tag(Mode.calendar)
                    Text("List").tag(Mode.list)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if displayMode == .calendar {
                    DatePicker(
                        "Select date",
                        selection: $viewModel.selectedDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .padding(.horizontal)
                    .onChange(of: viewModel.selectedDate) { _, _ in
                        Task { await viewModel.load() }
                    }

                    eventList(viewModel.eventsForSelectedDate)
                } else {
                    eventList(viewModel.events)
                }
            }
            .navigationTitle("Calendar")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.beginCreate()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add event")
                }
            }
            .sheet(isPresented: $viewModel.showEditor) {
                EventEditorView(viewModel: viewModel)
            }
            .task {
                await viewModel.load()
            }
            .refreshable {
                await viewModel.load()
            }
            .alert(
                "Calendar Error",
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

    @ViewBuilder
    private func eventList(_ items: [CalendarEvent]) -> some View {
        if items.isEmpty {
            ContentUnavailableView(
                "No events",
                systemImage: "calendar.badge.exclamationmark",
                description: Text("Tap + to add your first shared event.")
            )
        } else {
            List(items) { event in
                Button {
                    viewModel.beginEdit(event)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(event.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(event.startAt.formattedDayMonthTime())
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let location = event.location, !location.isEmpty {
                            Label(location, systemImage: "mappin.and.ellipse")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .swipeActions {
                    Button(role: .destructive) {
                        Task { await viewModel.delete(event) }
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
            .listStyle(.plain)
        }
    }
}

#Preview {
    CalendarScreen(
        viewModel: CalendarViewModel(
            user: AuthenticatedUser(id: UUID(), email: "preview@familyos.app"),
            household: Household(
                id: UUID(),
                name: "Preview",
                inviteCode: "ABC",
                createdBy: UUID(),
                createdAt: Date()
            ),
            calendarService: PreviewFactory.container.calendarService,
            medicationService: PreviewFactory.container.medicationService
        )
    )
}
