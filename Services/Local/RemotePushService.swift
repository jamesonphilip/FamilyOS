import Foundation
import UIKit
import Supabase

/// Registers the device APNs token with Supabase so that server-side Edge
/// Functions can deliver cross-device push notifications for medication
/// reminders and task updates.
///
/// Usage:
///   1. Call `register(deviceToken:userId:)` from
///      `application(_:didRegisterForRemoteNotificationsWithDeviceToken:)`.
///   2. Call `unregister(userId:)` on sign-out.
///
/// The token is stored in the `push_tokens` table (see schema_push_tokens.sql).
final class RemotePushService: Sendable {
    private let provider: SupabaseClientProvider

    init(provider: SupabaseClientProvider) {
        self.provider = provider
    }

    /// Upserts the APNs token for this user+device into the push_tokens table.
    func register(deviceToken: Data, userId: UUID) async throws {
        let token = deviceToken
            .map { String(format: "%02x", $0) }
            .joined()

        struct PushTokenPayload: Encodable {
            let userId: UUID
            let token: String
            let platform: String
            let updatedAt: Date

            enum CodingKeys: String, CodingKey {
                case userId = "user_id"
                case token
                case platform
                case updatedAt = "updated_at"
            }
        }

        try await provider.client.database
            .from("push_tokens")
            .upsert(
                values: PushTokenPayload(
                    userId: userId,
                    token: token,
                    platform: "apns",
                    updatedAt: Date()
                ),
                onConflict: "user_id,token"
            )
            .execute()
    }

    /// Removes the device token on sign-out so the user stops receiving
    /// notifications on this device.
    func unregister(deviceToken: Data, userId: UUID) async throws {
        let token = deviceToken
            .map { String(format: "%02x", $0) }
            .joined()

        try await provider.client.database
            .from("push_tokens")
            .delete()
            .eq("user_id", value: userId.uuidString)
            .eq("token", value: token)
            .execute()
    }
}
