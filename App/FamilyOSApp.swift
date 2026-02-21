import SwiftUI

@main
struct FamilyOSApp: App {
    @StateObject private var container: AppContainer
    @StateObject private var appViewModel: AppViewModel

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
        }
    }
}
