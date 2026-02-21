import SwiftUI

struct RootView: View {
    @EnvironmentObject private var container: AppContainer
    @EnvironmentObject private var appViewModel: AppViewModel

    var body: some View {
        Group {
            switch appViewModel.route {
            case .loading:
                ProgressView("Loading FamilyOS...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

            case .auth:
                SignInView(
                    viewModel: AuthViewModel(
                        authService: container.authService,
                        onSignedIn: { user in
                            await appViewModel.setSignedIn(user: user)
                        }
                    )
                )

            case .onboarding:
                if let user = appViewModel.currentUser {
                    OnboardingView(
                        viewModel: OnboardingViewModel(
                            user: user,
                            householdService: container.householdService,
                            onCompleted: { household in
                                appViewModel.setHousehold(household)
                            }
                        )
                    )
                } else {
                    ProgressView()
                }

            case .main:
                if let user = appViewModel.currentUser, let household = appViewModel.household {
                    MainTabView(user: user, household: household)
                } else {
                    ProgressView()
                }
            }
        }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { appViewModel.globalError != nil },
                set: { _ in appViewModel.globalError = nil }
            ),
            actions: {
                Button("OK", role: .cancel) {}
            },
            message: {
                Text(appViewModel.globalError ?? "")
            }
        )
    }
}
