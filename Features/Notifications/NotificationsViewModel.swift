import Foundation

@MainActor
final class NotificationsViewModel: ObservableObject {
    @Published var items: [NotificationItem] = []

    private let notificationService: NotificationServicing

    init(notificationService: NotificationServicing) {
        self.notificationService = notificationService
    }

    func load() async {
        items = await notificationService.recentInAppNotifications(limit: 50)
    }
}
