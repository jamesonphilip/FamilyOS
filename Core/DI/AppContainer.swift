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

    init(
        authService: AuthServicing,
        householdService: HouseholdServicing,
        calendarService: CalendarServicing,
        journalService: JournalServicing,
        medicationService: MedicationServicing,
        taskService: TaskServicing,
        notificationService: NotificationServicing
    ) {
        self.authService = authService
        self.householdService = householdService
        self.calendarService = calendarService
        self.journalService = journalService
        self.medicationService = medicationService
        self.taskService = taskService
        self.notificationService = notificationService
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
            notificationService: LocalNotificationService()
        )
    }
}
