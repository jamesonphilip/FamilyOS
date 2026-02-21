import PhotosUI
import SwiftUI

struct JournalEditorView: View {
    @ObservedObject var viewModel: JournalViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Memory") {
                    DatePicker("Date", selection: $viewModel.draft.date)
                    TextField("What happened?", text: $viewModel.draft.note, axis: .vertical)
                        .lineLimit(3...8)
                }

                Section("Photos") {
                    PhotosPicker(
                        selection: $viewModel.selectedPhotos,
                        maxSelectionCount: 6,
                        matching: .images,
                        photoLibrary: .shared()
                    ) {
                        Label("Choose Photos", systemImage: "photo.on.rectangle.angled")
                    }

                    if !viewModel.selectedImages.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(Array(viewModel.selectedImages.enumerated()), id: \.offset) { item in
                                    Image(uiImage: item.element)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 90, height: 90)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                    }
                }

                Section("Tag family") {
                    if viewModel.familyMembers.isEmpty {
                        Text("Add family members in Meds to tag them here.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.familyMembers) { member in
                            Toggle(member.name, isOn: Binding(
                                get: { viewModel.draft.taggedMemberIDs.contains(member.id) },
                                set: { selected in
                                    if selected {
                                        viewModel.draft.taggedMemberIDs.insert(member.id)
                                    } else {
                                        viewModel.draft.taggedMemberIDs.remove(member.id)
                                    }
                                }
                            ))
                        }
                    }
                }
            }
            .navigationTitle("New Memory")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        Task {
                            await viewModel.saveEntry()
                            if viewModel.errorMessage == nil {
                                dismiss()
                            }
                        }
                    }
                    .disabled(viewModel.isSaving)
                }
            }
            .onChange(of: viewModel.selectedPhotos) { _, _ in
                Task {
                    await viewModel.loadSelectedImages()
                }
            }
        }
    }
}
