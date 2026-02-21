import SwiftUI

struct InviteManagementView: View {
    @StateObject var viewModel: InviteManagementViewModel

    var body: some View {
        List {
            Section("Create Invite") {
                TextField("Email (optional)", text: $viewModel.inviteEmail)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)

                Picker("Role", selection: $viewModel.selectedRole) {
                    ForEach(MembershipRole.allCases, id: \.self) { role in
                        Text(role.rawValue.capitalized).tag(role)
                    }
                }

                Button {
                    Task { await viewModel.createInvite() }
                } label: {
                    HStack {
                        Spacer()
                        Text("Generate Invite")
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

            Section("Active Invites") {
                if viewModel.invites.isEmpty {
                    Text("No invites yet.")
                        .foregroundStyle(.secondary)
                }

                ForEach(viewModel.invites.filter { $0.status == .pending }) { invite in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(invite.email ?? "Code-only invite")
                            .font(.headline)
                        Text("Code: \(invite.inviteCode)")
                            .font(.subheadline.monospaced())
                        Text("Expires \(invite.expiresAt.formattedDayMonthTime())")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        ShareLink(
                            item: viewModel.inviteShareMessage(for: invite),
                            label: {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }
                        )

                        Button("Revoke", role: .destructive) {
                            Task { await viewModel.revoke(invite) }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            if let error = viewModel.errorMessage {
                Section {
                    Text(error)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Invites")
        .task {
            await viewModel.load()
        }
    }
}
