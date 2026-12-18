import Foundation
import Observation

/// Decides *when* to sync. Triggers: app start, network coming back, app
/// returning to the foreground, a visit being saved, pull to refresh, and a
/// timer for the next scheduled retry. The `SyncEngine` decides *what* to send.
@MainActor
@Observable
final class SyncCoordinator {
    private(set) var isOnline: Bool
    private(set) var isSyncing = false
    /// Bumped whenever stored visits may have changed, so screens reload.
    private(set) var revision = 0

    @ObservationIgnored private let engine: SyncEngine
    @ObservationIgnored private let connectivity: ConnectivityProviding
    @ObservationIgnored private var monitorTask: Task<Void, Never>?
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    @ObservationIgnored private var activeSyncs = 0

    init(engine: SyncEngine, connectivity: ConnectivityProviding) {
        self.engine = engine
        self.connectivity = connectivity
        isOnline = connectivity.isOnline
    }

    func start() {
        guard monitorTask == nil else { return }
        monitorTask = Task { [weak self, engine, connectivity] in
            try? await engine.recoverInterruptedSyncs()
            self?.visitsChanged()
            for await online in connectivity.statusUpdates() {
                guard let self else { return }
                self.isOnline = online
                if online { await self.syncNow() }
            }
        }
    }

    func visitsChanged() {
        revision += 1
    }

    /// - Parameter userInitiated: true for "Sync now" and pull to refresh,
    ///   which also retry failed visits without waiting for their backoff.
    func syncNow(userInitiated: Bool = false) async {
        activeSyncs += 1
        isSyncing = true
        defer {
            activeSyncs -= 1
            isSyncing = activeSyncs > 0
        }

        _ = try? await engine.syncDueVisits(retryFailedNow: userInitiated) { [weak self] in
            await self?.visitsChanged()
        }
        visitsChanged()
        await scheduleNextRetry()
    }

    private func scheduleNextRetry() async {
        retryTask?.cancel()
        guard let next = try? await engine.nextRetryDate() else { return }
        let delay = max(0.5, next.timeIntervalSinceNow)
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            await self?.syncNow()
        }
    }
}
