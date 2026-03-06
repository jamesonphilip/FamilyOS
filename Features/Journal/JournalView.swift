import PhotosUI
import SwiftUI

struct JournalView: View {
    @StateObject var viewModel: JournalViewModel

    var body: some View {
        NavigationStack {
            List {
                if viewModel.displayedEntries.isEmpty {
                    ContentUnavailableView(
                        viewModel.searchText.isEmpty ? "No memories yet" : "No results",
                        systemImage: "book.closed",
                        description: Text(
                            viewModel.searchText.isEmpty
                                ? "Tap + to add your first journal entry."
                                : "Try a different search term."
                        )
                    )
                    .listRowSeparator(.hidden)
                }

                ForEach(viewModel.displayedEntries) { entry in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(entry.entryAt.formattedDayMonthTime())
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if !entry.note.isEmpty {
                            Text(entry.note)
                                .font(.body)
                        }

                        if !entry.photoURLs.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(entry.photoURLs, id: \.self) { path in
                                        CachedRemoteImageView(path: path, service: viewModel.imageService)
                                            .frame(width: 140, height: 140)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                }
                            }
                        }

                        if !entry.taggedMemberIDs.isEmpty {
                            Text(
                                entry.taggedMemberIDs
                                    .map { viewModel.memberName(for: $0) }
                                    .joined(separator: ", ")
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 8)
                    .swipeActions {
                        Button(role: .destructive) {
                            Task { await viewModel.delete(entry) }
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }

                if viewModel.hasMore && viewModel.searchText.isEmpty {
                    HStack {
                        Spacer()
                        if viewModel.isLoadingMore {
                            ProgressView()
                        } else {
                            Color.clear.frame(height: 1)
                        }
                        Spacer()
                    }
                    .listRowSeparator(.hidden)
                    .onAppear {
                        Task { await viewModel.loadMore() }
                    }
                }
            }
            .listStyle(.plain)
            .searchable(text: $viewModel.searchText, prompt: "Search memories")
            .navigationTitle("Journal")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.openComposer()
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showComposer) {
                JournalEditorView(viewModel: viewModel)
            }
            .task {
                await viewModel.load()
            }
            .refreshable {
                await viewModel.load()
            }
            .alert(
                "Journal Error",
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
    JournalView(
        viewModel: JournalViewModel(
            user: AuthenticatedUser(id: UUID(), email: "preview@familyos.app"),
            household: Household(
                id: UUID(),
                name: "Preview",
                inviteCode: "ABC",
                createdBy: UUID(),
                createdAt: Date()
            ),
            journalService: PreviewFactory.container.journalService,
            medicationService: PreviewFactory.container.medicationService
        )
    )
}
