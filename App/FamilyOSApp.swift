import SwiftUI
import UIKit

@main
struct FamilyOSApp: App {
    @StateObject private var container: AppContainer
    @StateObject private var appViewModel: AppViewModel
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        let resolvedContainer: AppContainer
        if let live = try? AppContainer.live() {
            resolvedContainer = live
        } else {
            resolvedContainer = PreviewFactory.container
        }

        _container = StateObject(wrappedValue: resolvedContainer)
        _appViewModel = StateObject(wrappedValue: AppViewModel(container: resolvedContainer))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(container)
                .environmentObject(appViewModel)
                .task {
                    await appViewModel.start()
                }
                .onReceive(NotificationCenter.default.publisher(for: .apnsTokenRegistered)) { note in
                    guard
                        let token = note.object as? Data,
                        let userId = appViewModel.currentUser?.id
                    else { return }
                    Task {
                        try? await container.remotePushService?.register(
                            deviceToken: token,
                            userId: userId
                        )
                    }
                }
        }
    }
}

// MARK: - App delegate for APNs token registration

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UIApplication.shared.registerForRemoteNotifications()
        return true
    }

    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        NotificationCenter.default.post(
            name: .apnsTokenRegistered,
            object: deviceToken
        )
    }

    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        // Non-fatal: local notifications still work
        print("[APNs] Failed to register: \(error.localizedDescription)")
    }
}

extension Notification.Name {
    static let apnsTokenRegistered = Notification.Name("familyos.apnsTokenRegistered")
}
