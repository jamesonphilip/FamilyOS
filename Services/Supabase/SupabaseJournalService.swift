import Foundation
import Supabase
import UIKit

final class SupabaseJournalService: JournalServicing {
    private let provider: SupabaseClientProvider
    private let imageCache: ImageCaching
    private let bucketName = "journal-photos"

    init(provider: SupabaseClientProvider, imageCache: ImageCaching) {
        self.provider = provider
        self.imageCache = imageCache
    }

    func fetchEntries(householdId: UUID, limit: Int, offset: Int) async throws -> [JournalEntry] {
        try await provider.client.database
            .from(SupabaseTable.journalEntries)
            .select()
            .eq("household_id", value: householdId.uuidString)
            .order("entry_at", ascending: false)
            .range(from: offset, to: offset + limit - 1)
            .execute()
            .value
    }

    func createEntry(
        householdId: UUID,
        authorId: UUID,
        note: String,
        entryAt: Date,
        taggedMemberIDs: [UUID],
        images: [UIImage]
    ) async throws -> JournalEntry {
        if note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && images.isEmpty {
            throw AppError.validation("Add a note or at least one photo.")
        }

        let photoPaths = try await uploadImages(images, householdId: householdId, userId: authorId)

        struct EntryPayload: Encodable {
            let householdId: UUID
            let authorId: UUID
            let note: String
            let photoURLs: [String]
            let taggedMemberIDs: [UUID]
            let entryAt: Date

            enum CodingKeys: String, CodingKey {
                case householdId = "household_id"
                case authorId = "author_id"
                case note
                case photoURLs = "photo_urls"
                case taggedMemberIDs = "tagged_member_ids"
                case entryAt = "entry_at"
            }
        }

        let entries: [JournalEntry] = try await provider.client.database
            .from(SupabaseTable.journalEntries)
            .insert(
                values: [
                    EntryPayload(
                        householdId: householdId,
                        authorId: authorId,
                        note: note,
                        photoURLs: photoPaths,
                        taggedMemberIDs: taggedMemberIDs,
                        entryAt: entryAt
                    )
                ],
                returning: .representation
            )
            .execute()
            .value

        guard let entry = entries.first else {
            throw AppError.network("Could not create journal entry.")
        }

        return entry
    }

    func deleteEntry(id: UUID) async throws {
        try await provider.client.database
            .from(SupabaseTable.journalEntries)
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }

    func downloadImage(from remotePath: String) async throws -> UIImage {
        guard let url = URL(string: "familyos://\(remotePath)") else {
            throw AppError.validation("Invalid image path")
        }

        if let cached = imageCache.image(for: url) {
            return cached
        }

        let data = try await provider.client.storage
            .from(bucketName)
            .download(path: remotePath)

        guard let image = UIImage(data: data) else {
            throw AppError.network("Could not decode image")
        }

        imageCache.setImage(image, for: url)
        return image
    }

    private func uploadImages(_ images: [UIImage], householdId: UUID, userId: UUID) async throws -> [String] {
        var paths: [String] = []

        for image in images {
            guard let data = image.jpegData(compressionQuality: 0.82) else {
                continue
            }

            let path = SupabaseHelpers.storagePath(householdId: householdId, userId: userId)
            try await provider.client.storage
                .from(bucketName)
                .upload(
                    path: path,
                    file: data,
                    options: FileOptions(contentType: "image/jpeg", upsert: false)
                )
            paths.append(path)
        }

        return paths
    }
}
