import SwiftUI

@main
struct FieldVisitsApp: App {
    @State private var container = AppContainer()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TodayView(container: container)
                .tint(Palette.accent)
                .task { container.syncCoordinator.start() }
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    Task { await container.syncCoordinator.syncNow() }
                }
        }
    }
}
