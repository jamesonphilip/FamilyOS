import SwiftUI

struct EventEditorView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Event") {
                    TextField("Title", text: $viewModel.draft.title)
                    Toggle("All-day", isOn: $viewModel.draft.allDay)
                    DatePicker("Starts", selection: $viewModel.draft.startAt)
                    DatePicker("Ends", selection: $viewModel.draft.endAt)
                    TextField("Location (optional)", text: $viewModel.draft.location)
                    TextField("Notes", text: $viewModel.draft.notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Assign family members") {
                    if viewModel.familyMembers.isEmpty {
                        Text("Add family members in Meds first.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.familyMembers) { member in
                            Toggle(member.name, isOn: Binding(
                                get: { viewModel.draft.assignedMemberIDs.contains(member.id) },
                                set: { selected in
                                    if selected {
                                        viewModel.draft.assignedMemberIDs.insert(member.id)
                                    } else {
                                        viewModel.draft.assignedMemberIDs.remove(member.id)
                                    }
                                }
                            ))
                        }
                    }
                }
            }
            .navigationTitle(viewModel.editingEvent == nil ? "New Event" : "Edit Event")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task {
                            await viewModel.saveDraft()
                            if viewModel.errorMessage == nil {
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
