import SwiftUI

struct OnboardingView: View {
    @StateObject var viewModel: OnboardingViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Set Up Your Household")
                        .font(.largeTitle.bold())
                    Text("Create a family space or join one with an invite code.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Picker("Mode", selection: $viewModel.mode) {
                    Text("Create household").tag(OnboardingViewModel.Mode.create)
                    Text("Join household").tag(OnboardingViewModel.Mode.join)
                }
                .pickerStyle(.segmented)

                if viewModel.mode == .create {
                    TextField("Household name", text: $viewModel.householdName)
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                } else {
                    TextField("Invite code", text: $viewModel.inviteCode)
                        .textInputAutocapitalization(.characters)
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }

                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button {
                    Task { await viewModel.submit() }
                } label: {
                    if viewModel.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text(viewModel.mode == .create ? "Create Household" : "Join Household")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(20)
            .navigationBarHidden(true)
            .background(
                LinearGradient(
                    colors: [Color.green.opacity(0.18), Color.blue.opacity(0.08)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
        }
    }
}

#Preview {
    OnboardingView(
        viewModel: OnboardingViewModel(
            user: AuthenticatedUser(id: UUID(), email: "preview@familyos.app"),
            householdService: PreviewFactory.container.householdService,
            onCompleted: { _ in }
        )
    )
}
