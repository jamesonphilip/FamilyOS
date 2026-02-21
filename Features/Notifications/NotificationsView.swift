import SwiftUI

struct NotificationsView: View {
    @StateObject var viewModel: NotificationsViewModel

    var body: some View {
        List {
            if viewModel.items.isEmpty {
                ContentUnavailableView(
                    "No notifications yet",
                    systemImage: "bell",
                    description: Text("Recent reminders and actions will appear here.")
                )
                .listRowSeparator(.hidden)
            }

            ForEach(viewModel.items) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title).font(.headline)
                    Text(item.body).font(.subheadline)
                    Text(item.createdAt.formattedDayMonthTime())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }
        }
        .navigationTitle("Notifications")
        .task {
            await viewModel.load()
        }
    }
}
