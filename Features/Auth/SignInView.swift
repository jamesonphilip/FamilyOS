import SwiftUI

struct SignInView: View {
    @StateObject var viewModel: AuthViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Welcome to FamilyOS")
                            .font(.largeTitle.bold())
                        Text("Keep your household in sync with shared schedules, meds, tasks, and memories.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Group {
                        TextField("Email", text: $viewModel.email)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.emailAddress)
                            .textContentType(.emailAddress)

                        SecureField("Password", text: $viewModel.password)
                            .textContentType(.password)
                    }
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityLabel("Error: \(error)")
                    }

                    Button {
                        Task { await viewModel.signIn() }
                    } label: {
                        if viewModel.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text("Sign In")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .frame(maxWidth: .infinity)

                    HStack {
                        NavigationLink("Create account") {
                            SignUpView(viewModel: viewModel)
                        }
                        Spacer()
                        NavigationLink("Forgot password?") {
                            ForgotPasswordView(viewModel: viewModel)
                        }
                    }
                    .font(.subheadline)
                }
                .padding(20)
            }
            .background(
                LinearGradient(
                    colors: [Color.orange.opacity(0.16), Color.blue.opacity(0.08)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationBarHidden(true)
        }
    }
}

#Preview {
    SignInView(
        viewModel: AuthViewModel(
            authService: PreviewFactory.container.authService,
            onSignedIn: { _ in }
        )
    )
}
