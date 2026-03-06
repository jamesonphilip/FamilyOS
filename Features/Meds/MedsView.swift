import SwiftUI

struct MedsView: View {
    @StateObject var viewModel: MedsViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.familyMembers) { member in
                            Button {
                                viewModel.selectedMemberId = member.id
                            } label: {
                                Text(member.name)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(
                                        viewModel.selectedMemberId == member.id ? Color.accentColor : Color(.secondarySystemFill),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(viewModel.selectedMemberId == member.id ? .white : .primary)
                            }
                        }

                        Button {
                            viewModel.beginAddFamilyMember()
                        } label: {
                            Label("Add", systemImage: "plus")
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(.thinMaterial, in: Capsule())
                        }
                    }
                    .padding(.horizontal)
                }

                if viewModel.displayItems.isEmpty {
                    ContentUnavailableView(
                        "No medications",
                        systemImage: "pills",
                        description: Text("Add a medication to start tracking doses.")
                    )
                } else {
                    List {
                        ForEach(viewModel.displayItems) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(item.medication.name)
                                            .font(.headline)
                                        Text("\(item.member?.name ?? "Member") • \(item.medication.dosage)")
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button("Edit") {
                                        viewModel.beginEditMedication(item)
                                    }
                                    .buttonStyle(.bordered)
                                }

                                if let schedule = item.schedule {
                                    Text(scheduleDescription(schedule))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                if let lastLog = item.lastLog {
                                    Text("Last: \(lastLog.status.rawValue.capitalized) at \(lastLog.takenAt.formattedDayMonthTime())")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                HStack {
                                    Button("Taken") {
                                        Task { await viewModel.mark(.taken, for: item) }
                                    }
                                    .buttonStyle(.borderedProminent)

                                    Button("Skipped") {
                                        Task { await viewModel.mark(.skipped, for: item) }
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                            .padding(.vertical, 4)
                            .swipeActions {
                                Button(role: .destructive) {
                                    Task { await viewModel.deleteMedication(item) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Search medications")
            .navigationTitle("Meds")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.beginAddMedication()
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showMedicationEditor) {
                MedicationEditorView(viewModel: viewModel)
            }
            .sheet(isPresented: $viewModel.showFamilyMemberEditor) {
                FamilyMemberEditorView(viewModel: viewModel)
            }
            .task {
                await viewModel.load()
            }
            .refreshable {
                await viewModel.load()
            }
            .alert(
                "Medication Error",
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

    private func scheduleDescription(_ schedule: MedicationSchedule) -> String {
        switch schedule.frequency {
        case .interval:
            return "Every \(schedule.intervalHours ?? 8) hour(s)"
        case .daily:
            return "Daily at \(schedule.timesOfDay.joined(separator: ", "))"
        case .weekly:
            return "Weekly at \(schedule.timesOfDay.joined(separator: ", "))"
        }
    }
}

#Preview {
    MedsView(
        viewModel: MedsViewModel(
            user: AuthenticatedUser(id: UUID(), email: "preview@familyos.app"),
            household: Household(
                id: UUID(),
                name: "Preview",
                inviteCode: "ABC",
                createdBy: UUID(),
                createdAt: Date()
            ),
            medicationService: PreviewFactory.container.medicationService,
            notificationService: PreviewFactory.container.notificationService
        )
    )
}
