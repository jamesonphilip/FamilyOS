import SwiftUI

struct SettingsView: View {
    @StateObject var viewModel: SettingsViewModel

    var body: some View {
        NavigationStack {
            List {
                Section("Household") {
                    Text(viewModel.household.name)
                        .font(.headline)
                    Label("Invite Code: \(viewModel.household.inviteCode)", systemImage: "person.2")
                        .font(.subheadline.monospaced())

                    NavigationLink("Manage Invites") {
                        InviteManagementView(viewModel: viewModel.makeInviteViewModel())
                    }
                }

                Section("Notifications") {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(viewModel.notificationsEnabled ? "Enabled" : "Disabled")
                            .foregroundStyle(viewModel.notificationsEnabled ? .green : .secondary)
                    }

                    Button(viewModel.notificationsEnabled ? "Notifications Enabled" : "Enable Notifications") {
                        Task { await viewModel.requestNotificationAccess() }
                    }
                    .disabled(viewModel.notificationsEnabled)

                    NavigationLink("In-App Notification Feed") {
                        NotificationsView(viewModel: viewModel.makeNotificationsViewModel())
                    }
                }

                Section("Account") {
                    Text(viewModel.user.email ?? "Signed in")
                        .foregroundStyle(.secondary)

                    Button(role: .destructive) {
                        Task { await viewModel.signOut() }
                    } label: {
                        Text("Log Out")
                    }
                }
            }
            .navigationTitle("Settings")
            .task {
                await viewModel.refreshNotificationStatus()
            }
            .alert(
                "Settings Error",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { _ in viewModel.errorMessage = nil }
                ),
                actions: {
                    Button("OK", role: .cancel) {}
                },
                message: {
                    Text(viewModel.errorMessage ?? "")
                }
            )
        }
    }
}

#Preview {
    SettingsView(
        viewModel: SettingsViewModel(
            user: AuthenticatedUser(id: UUID(), email: "preview@familyos.app"),
            household: Household(
                id: UUID(),
                name: "Preview",
                inviteCode: "ABC123",
                createdBy: UUID(),
                createdAt: Date()
            ),
            householdService: PreviewFactory.container.householdService,
            notificationService: PreviewFactory.container.notificationService,
            onSignOut: {}
        )
    )
}
