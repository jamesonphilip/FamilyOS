import SwiftUI

struct FamilyMemberEditorView: View {
    @ObservedObject var viewModel: MedsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Family Member") {
                    TextField("Name", text: $viewModel.familyMemberDraft.name)
                }
            }
            .navigationTitle("Add Family Member")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task {
                            await viewModel.saveFamilyMember()
                            if viewModel.errorMessage == nil {
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.familyMemberDraft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
