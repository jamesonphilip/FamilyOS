import SwiftUI

struct MedicationEditorView: View {
    @ObservedObject var viewModel: MedsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Medication") {
                    Picker("Family Member", selection: Binding(
                        get: { viewModel.medicationDraft.familyMemberId },
                        set: { viewModel.medicationDraft.familyMemberId = $0 }
                    )) {
                        ForEach(viewModel.familyMembers) { member in
                            Text(member.name).tag(Optional(member.id))
                        }
                    }

                    TextField("Name", text: $viewModel.medicationDraft.name)
                    TextField("Dosage", text: $viewModel.medicationDraft.dosage)
                    TextField("Instructions", text: $viewModel.medicationDraft.instructions)
                }

                Section("Schedule") {
                    Picker("Frequency", selection: $viewModel.medicationDraft.frequency) {
                        Text("Daily").tag(MedicationFrequency.daily)
                        Text("Weekly").tag(MedicationFrequency.weekly)
                        Text("Interval").tag(MedicationFrequency.interval)
                    }

                    if viewModel.medicationDraft.frequency == .interval {
                        Stepper(
                            "Every \(viewModel.medicationDraft.intervalHours) hour(s)",
                            value: $viewModel.medicationDraft.intervalHours,
                            in: 1...24
                        )
                    } else {
                        ForEach(Array(viewModel.medicationDraft.timesOfDay.enumerated()), id: \.offset) { index, value in
                            HStack {
                                TextField("HH:mm", text: Binding(
                                    get: { viewModel.medicationDraft.timesOfDay[safe: index] ?? value },
                                    set: { newValue in
                                        if viewModel.medicationDraft.timesOfDay.indices.contains(index) {
                                            viewModel.medicationDraft.timesOfDay[index] = newValue
                                        }
                                    }
                                ))
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()

                                if viewModel.medicationDraft.timesOfDay.count > 1 {
                                    Button(role: .destructive) {
                                        viewModel.medicationDraft.timesOfDay.remove(at: index)
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                }
                            }
                        }

                        Button {
                            viewModel.medicationDraft.timesOfDay.append("12:00")
                        } label: {
                            Label("Add Time", systemImage: "plus.circle")
                        }
                    }

                    DatePicker("Start", selection: $viewModel.medicationDraft.startDate, displayedComponents: .date)
                    Toggle("Set End Date", isOn: Binding(
                        get: { viewModel.medicationDraft.endDate != nil },
                        set: { enabled in
                            viewModel.medicationDraft.endDate = enabled ? Date().addingTimeInterval(86_400 * 7) : nil
                        }
                    ))
                    if viewModel.medicationDraft.endDate != nil {
                        DatePicker(
                            "End",
                            selection: Binding(
                                get: { viewModel.medicationDraft.endDate ?? Date() },
                                set: { viewModel.medicationDraft.endDate = $0 }
                            ),
                            displayedComponents: .date
                        )
                    }
                }
            }
            .navigationTitle(viewModel.editingMedicationId == nil ? "New Medication" : "Edit Medication")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task {
                            await viewModel.saveMedication()
                            if viewModel.errorMessage == nil {
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.medicationDraft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
