import Foundation
import UIKit

protocol JournalServicing {
    func fetchEntries(householdId: UUID, limit: Int, offset: Int) async throws -> [JournalEntry]
    func createEntry(householdId: UUID, authorId: UUID, note: String, entryAt: Date, taggedMemberIDs: [UUID], images: [UIImage]) async throws -> JournalEntry
    func deleteEntry(id: UUID) async throws
    func downloadImage(from remotePath: String) async throws -> UIImage
}
