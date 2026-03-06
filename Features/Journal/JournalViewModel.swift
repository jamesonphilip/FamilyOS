import Foundation
import PhotosUI
import UIKit

@MainActor
final class JournalViewModel: ObservableObject {
    @Published var entries: [JournalEntry] = []
    @Published var familyMembers: [FamilyMember] = []
    @Published var showComposer = false
    @Published var draft = JournalDraft()
    @Published var selectedPhotos: [PhotosPickerItem] = []
    @Published var selectedImages: [UIImage] = []
    @Published var isSaving = false
    @Published var isLoading = false
    @Published var isLoadingMore = false
    @Published var hasMore = true
    @Published var errorMessage: String?
    @Published var searchText = ""

    private let pageSize = 25

    var displayedEntries: [JournalEntry] {
        guard !searchText.isEmpty else { return entries }
        let query = searchText.lowercased()
        return entries.filter { entry in
            entry.note.lowercased().contains(query) ||
            entry.taggedMemberIDs.contains { memberName(for: $0).lowercased().contains(query) }
        }
    }

    let user: AuthenticatedUser
    let household: Household

    private let journalService: JournalServicing
    private let medicationService: MedicationServicing

    init(
        user: AuthenticatedUser,
        household: Household,
        journalService: JournalServicing,
        medicationService: MedicationServicing
    ) {
        self.user = user
        self.household = household
        self.journalService = journalService
        self.medicationService = medicationService
    }

    func load() async {
        isLoading = true
        hasMore = true
        defer { isLoading = false }

        do {
            async let entriesTask = journalService.fetchEntries(
                householdId: household.id,
                limit: pageSize,
                offset: 0
            )
            async let membersTask = medicationService.fetchFamilyMembers(householdId: household.id)
            let fetched = try await entriesTask
            entries = fetched
            familyMembers = try await membersTask
            hasMore = fetched.count == pageSize
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func loadMore() async {
        guard !isLoadingMore, hasMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let fetched = try await journalService.fetchEntries(
                householdId: household.id,
                limit: pageSize,
                offset: entries.count
            )
            entries.append(contentsOf: fetched)
            hasMore = fetched.count == pageSize
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func openComposer() {
        draft = JournalDraft()
        selectedPhotos = []
        selectedImages = []
        showComposer = true
    }

    func loadSelectedImages() async {
        var images: [UIImage] = []
        for item in selectedPhotos {
            if let data = try? await item.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                images.append(image)
            }
        }
        selectedImages = images
    }

    func saveEntry() async {
        isSaving = true
        defer { isSaving = false }

        do {
            let entry = try await journalService.createEntry(
                householdId: household.id,
                authorId: user.id,
                note: draft.note,
                entryAt: draft.date,
                taggedMemberIDs: Array(draft.taggedMemberIDs),
                images: selectedImages
            )
            entries.insert(entry, at: 0)
            showComposer = false
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func delete(_ entry: JournalEntry) async {
        do {
            try await journalService.deleteEntry(id: entry.id)
            entries.removeAll { $0.id == entry.id }
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func memberName(for memberID: UUID) -> String {
        familyMembers.first(where: { $0.id == memberID })?.name ?? "Unknown"
    }

    var imageService: JournalServicing {
        journalService
    }
}
