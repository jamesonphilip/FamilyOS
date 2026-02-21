import Foundation

actor InAppNotificationStore {
    private let key = "in_app_notification_feed"
    private let maxItems = 100
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func append(title: String, body: String, relatedType: String, relatedId: String?) {
        var items = load()
        items.insert(
            NotificationItem(
                id: UUID(),
                title: title,
                body: body,
                createdAt: Date(),
                relatedType: relatedType,
                relatedId: relatedId
            ),
            at: 0
        )

        if items.count > maxItems {
            items = Array(items.prefix(maxItems))
        }

        if let data = try? JSONCoding.encoder.encode(items) {
            defaults.set(data, forKey: key)
        }
    }

    func recent(limit: Int) -> [NotificationItem] {
        Array(load().prefix(max(1, limit)))
    }

    private func load() -> [NotificationItem] {
        guard
            let data = defaults.data(forKey: key),
            let items = try? JSONCoding.decoder.decode([NotificationItem].self, from: data)
        else {
            return []
        }
        return items
    }
}
