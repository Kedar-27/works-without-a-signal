import Foundation
import SwiftData

/// Composition root: builds every dependency once and hands out view models.
/// The only place that knows which concrete types back the domain protocols.
@MainActor
final class AppContainer {
    let syncCoordinator: SyncCoordinator
    #if DEBUG
    let debugPanel: DebugPanelModel
    #endif

    private let repository: VisitRepository
    private let clock: DateProviding = SystemClock()

    init() {
        let modelContainer: ModelContainer
        do {
            modelContainer = try VisitStore.makeContainer()
        } catch {
            fatalError("Couldn’t open the visit store: \(error)")
        }

        let repository = SwiftDataVisitRepository(modelContainer: modelContainer)
        let api = StubVisitAPI()
        let connectivity = ConnectivityService()
        let engine = SyncEngine(
            repository: repository,
            uploader: api,
            connectivity: connectivity,
            clock: clock
        )
        let coordinator = SyncCoordinator(engine: engine, connectivity: connectivity)

        self.repository = repository
        self.syncCoordinator = coordinator
        #if DEBUG
        self.debugPanel = DebugPanelModel(connectivity: connectivity, api: api) {
            await coordinator.syncNow(userInitiated: true)
        }
        #endif
    }

    func makeTodayViewModel() -> TodayViewModel {
        TodayViewModel(fetchToday: FetchTodayVisitsUseCase(repository: repository, clock: clock))
    }

    func makeLogVisitViewModel() -> LogVisitViewModel {
        let coordinator = syncCoordinator
        return LogVisitViewModel(logVisit: LogVisitUseCase(repository: repository, clock: clock)) {
            coordinator.visitsChanged()
            Task { await coordinator.syncNow() }
        }
    }
}
