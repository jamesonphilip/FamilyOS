import SwiftUI

struct MainTabView: View {
    let user: AuthenticatedUser
    let household: Household

    @EnvironmentObject private var container: AppContainer
    @EnvironmentObject private var appViewModel: AppViewModel

    var body: some View {
        TabView {
            HomeView(
                viewModel: HomeViewModel(
                    user: user,
                    household: household,
                    calendarService: container.calendarService,
                    journalService: container.journalService,
                    medicationService: container.medicationService,
                    taskService: container.taskService,
                    notificationService: container.notificationService
                )
            )
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }

            CalendarScreen(
                viewModel: CalendarViewModel(
                    user: user,
                    household: household,
                    calendarService: container.calendarService,
                    medicationService: container.medicationService
                )
            )
            .tabItem {
                Label("Calendar", systemImage: "calendar")
            }

            JournalView(
                viewModel: JournalViewModel(
                    user: user,
                    household: household,
                    journalService: container.journalService,
                    medicationService: container.medicationService
                )
            )
            .tabItem {
                Label("Journal", systemImage: "book.closed.fill")
            }

            MedsView(
                viewModel: MedsViewModel(
                    user: user,
                    household: household,
                    medicationService: container.medicationService,
                    notificationService: container.notificationService
                )
            )
            .tabItem {
                Label("Meds", systemImage: "pills.fill")
            }

            TasksView(
                viewModel: TasksViewModel(
                    user: user,
                    household: household,
                    taskService: container.taskService,
                    medicationService: container.medicationService,
                    notificationService: container.notificationService
                )
            )
            .tabItem {
                Label("Tasks", systemImage: "checklist")
            }

            SettingsView(
                viewModel: SettingsViewModel(
                    user: user,
                    household: household,
                    householdService: container.householdService,
                    notificationService: container.notificationService,
                    onSignOut: {
                        await appViewModel.signOut()
                    }
                )
            )
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
    }
}
