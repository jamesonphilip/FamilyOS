import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var notificationsEnabled = false
    @Published var isLoading = false
    @Published var errorMessage: String?

    let user: AuthenticatedUser
    let household: Household

    private let householdService: HouseholdServicing
    private let notificationService: NotificationServicing
    private let onSignOut: @Sendable () async -> Void

    init(
        user: AuthenticatedUser,
        household: Household,
        householdService: HouseholdServicing,
        notificationService: NotificationServicing,
        onSignOut: @escaping @Sendable () async -> Void
    ) {
        self.user = user
        self.household = household
        self.householdService = householdService
        self.notificationService = notificationService
        self.onSignOut = onSignOut
    }

    func refreshNotificationStatus() async {
        notificationsEnabled = await notificationService.authorizationStatus()
    }

    func requestNotificationAccess() async {
        do {
            notificationsEnabled = try await notificationService.requestAuthorization()
        } catch {
            errorMessage = AppError.from(error).localizedDescription
        }
    }

    func signOut() async {
        await onSignOut()
    }

    func makeInviteViewModel() -> InviteManagementViewModel {
        InviteManagementViewModel(
            household: household,
            user: user,
            householdService: householdService
        )
    }

    func makeNotificationsViewModel() -> NotificationsViewModel {
        NotificationsViewModel(notificationService: notificationService)
    }
}
