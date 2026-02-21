import Foundation

enum SupabaseHelpers {
    static func randomInviteCode(length: Int = 8) -> String {
        let charset = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<length).compactMap { _ in charset.randomElement() })
    }

    static func storagePath(householdId: UUID, userId: UUID, fileExtension: String = "jpg") -> String {
        let timestamp = Int(Date().timeIntervalSince1970)
        return "households/\(householdId.uuidString)/journal/\(userId.uuidString)/\(timestamp)-\(UUID().uuidString).\(fileExtension)"
    }
}
