import Foundation

@MainActor
final class AppContainer: ObservableObject {
    let authService: AuthServicing
    let householdService: HouseholdServicing
    let calendarService: CalendarServicing
    let journalService: JournalServicing
    let medicationService: MedicationServicing
    let taskService: TaskServicing
    let notificationService: NotificationServicing
    let remotePushService: RemotePushService?
    let auditLogService: AuditLogServicing?

    init(
        authService: AuthServicing,
        householdService: HouseholdServicing,
        calendarService: CalendarServicing,
        journalService: JournalServicing,
        medicationService: MedicationServicing,
        taskService: TaskServicing,
        notificationService: NotificationServicing,
        remotePushService: RemotePushService? = nil,
        auditLogService: AuditLogServicing? = nil
    ) {
        self.authService = authService
        self.householdService = householdService
        self.calendarService = calendarService
        self.journalService = journalService
        self.medicationService = medicationService
        self.taskService = taskService
        self.notificationService = notificationService
        self.remotePushService = remotePushService
        self.auditLogService = auditLogService
    }

    static func live() throws -> AppContainer {
        let config = try AppConfig.load()
        let provider = SupabaseClientProvider(config: config)
        let keychain = KeychainStore()
        let sessionStore = SessionStore(keychain: keychain)
        let imageCache = ImageCache()

        let authService = SupabaseAuthService(provider: provider, sessionStore: sessionStore)
        return AppContainer(
            authService: authService,
            householdService: SupabaseHouseholdService(provider: provider),
            calendarService: SupabaseCalendarService(provider: provider),
            journalService: SupabaseJournalService(provider: provider, imageCache: imageCache),
            medicationService: SupabaseMedicationService(provider: provider),
            taskService: SupabaseTaskService(provider: provider),
            notificationService: LocalNotificationService(),
            remotePushService: RemotePushService(provider: provider),
            auditLogService: SupabaseAuditLogService(provider: provider)
        )
    }
}
