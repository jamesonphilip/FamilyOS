import XCTest
@testable import FamilyOS

@MainActor
final class JournalViewModelTests: XCTestCase {

    // MARK: - Helpers

    private func makeViewModel(
        journalService: MockJournalService = MockJournalService(),
        medicationService: MockMedicationService = MockMedicationService()
    ) -> JournalViewModel {
        let user = AuthenticatedUser(id: UUID(), email: "parent@example.com")
        let household = Household(
            id: UUID(), name: "Home", inviteCode: "XYZ",
            createdBy: user.id, createdAt: Date()
        )
        return JournalViewModel(
            user: user,
            household: household,
            journalService: journalService,
            medicationService: medicationService
        )
    }

    // MARK: - Load

    func testLoadPopulatesEntries() async {
        let service = MockJournalService()
        service.entries = [
            JournalEntry(
                id: UUID(), householdId: UUID(), authorId: UUID(),
                note: "Beach day", photoURLs: [], taggedMemberIDs: [],
                entryAt: Date(), createdAt: Date()
            )
        ]

        let vm = makeViewModel(journalService: service)
        await vm.load()

        XCTAssertEqual(vm.entries.count, 1)
        XCTAssertEqual(vm.entries.first?.note, "Beach day")
        XCTAssertFalse(vm.isLoading)
    }

    func testLoadMoreAppendsPaginatedResults() async {
        let service = MockJournalService()
        service.entries = (0..<30).map { i in
            JournalEntry(
                id: UUID(), householdId: UUID(), authorId: UUID(),
                note: "Entry \(i)", photoURLs: [], taggedMemberIDs: [],
                entryAt: Date().addingTimeInterval(Double(-i * 3600)),
                createdAt: Date()
            )
        }

        let vm = makeViewModel(journalService: service)
        await vm.load()

        XCTAssertEqual(vm.entries.count, 25)
        XCTAssertTrue(vm.hasMore)

        await vm.loadMore()

        XCTAssertEqual(vm.entries.count, 30)
        XCTAssertFalse(vm.hasMore)
    }

    func testLoadMoreDoesNothingWhenNoMore() async {
        let service = MockJournalService()
        service.entries = [
            JournalEntry(
                id: UUID(), householdId: UUID(), authorId: UUID(),
                note: "Only entry", photoURLs: [], taggedMemberIDs: [],
                entryAt: Date(), createdAt: Date()
            )
        ]

        let vm = makeViewModel(journalService: service)
        await vm.load()
        XCTAssertFalse(vm.hasMore)

        await vm.loadMore()
        XCTAssertEqual(vm.entries.count, 1)
    }

    // MARK: - Search

    func testSearchFiltersEntriesByNote() async {
        let service = MockJournalService()
        service.entries = [
            JournalEntry(
                id: UUID(), householdId: UUID(), authorId: UUID(),
                note: "Beach day with the kids", photoURLs: [], taggedMemberIDs: [],
                entryAt: Date(), createdAt: Date()
            ),
            JournalEntry(
                id: UUID(), householdId: UUID(), authorId: UUID(),
                note: "Doctor appointment", photoURLs: [], taggedMemberIDs: [],
                entryAt: Date(), createdAt: Date()
            )
        ]

        let vm = makeViewModel(journalService: service)
        await vm.load()

        vm.searchText = "beach"
        XCTAssertEqual(vm.displayedEntries.count, 1)
        XCTAssertEqual(vm.displayedEntries.first?.note, "Beach day with the kids")
    }

    func testEmptySearchReturnsAllEntries() async {
        let service = MockJournalService()
        service.entries = (0..<5).map { i in
            JournalEntry(
                id: UUID(), householdId: UUID(), authorId: UUID(),
                note: "Entry \(i)", photoURLs: [], taggedMemberIDs: [],
                entryAt: Date(), createdAt: Date()
            )
        }

        let vm = makeViewModel(journalService: service)
        await vm.load()

        vm.searchText = ""
        XCTAssertEqual(vm.displayedEntries.count, vm.entries.count)
    }

    // MARK: - Save / Delete

    func testSaveEntryInsertsAtFront() async {
        let service = MockJournalService()
        let vm = makeViewModel(journalService: service)
        await vm.load()

        vm.draft.note = "New memory"
        vm.draft.date = Date()
        await vm.saveEntry()

        XCTAssertEqual(vm.entries.count, 1)
        XCTAssertEqual(vm.entries.first?.note, "New memory")
        XCTAssertFalse(vm.showComposer)
    }

    func testDeleteEntryRemovesFromList() async {
        let service = MockJournalService()
        let entry = JournalEntry(
            id: UUID(), householdId: UUID(), authorId: UUID(),
            note: "To delete", photoURLs: [], taggedMemberIDs: [],
            entryAt: Date(), createdAt: Date()
        )
        service.entries = [entry]

        let vm = makeViewModel(journalService: service)
        await vm.load()
        XCTAssertEqual(vm.entries.count, 1)

        await vm.delete(vm.entries[0])
        XCTAssertTrue(vm.entries.isEmpty)
    }
}
