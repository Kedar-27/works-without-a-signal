import Foundation

/// Drains the outbox: uploads every visit that is due, one at a time, and
/// records the result on the visit so nothing is lost if the app is killed.
actor SyncEngine {
    struct Report: Equatable, Sendable {
        var synced = 0
        var failed = 0
        var skippedOffline = false
    }

    private let repository: VisitRepository
    private let uploader: VisitUploading
    private let connectivity: ConnectivityProviding
    private let clock: DateProviding
    private let retryPolicy: RetryPolicy

    private var isRunning = false
    private var rerunRequested = false
    private var forceRequested = false

    init(
        repository: VisitRepository,
        uploader: VisitUploading,
        connectivity: ConnectivityProviding,
        clock: DateProviding,
        retryPolicy: RetryPolicy = RetryPolicy()
    ) {
        self.repository = repository
        self.uploader = uploader
        self.connectivity = connectivity
        self.clock = clock
        self.retryPolicy = retryPolicy
    }

    /// Puts visits left in `.syncing` (the app died mid-upload) back to `.pending`.
    /// Safe because uploads are idempotent on the visit id.
    func recoverInterruptedSyncs() async throws {
        for var visit in try await repository.unsyncedVisits() where visit.sync.status == .syncing {
            visit.sync.status = .pending
            try await repository.update(visit)
        }
    }

    /// Uploads every due visit. Calls made while a pass is running are folded
    /// into one extra pass, so a visit saved mid-sync is never missed.
    /// `onChange` runs after each visit's state is written.
    /// - Parameter retryFailedNow: when the person asks to sync, failed visits
    ///   are tried straight away instead of waiting for their backoff.
    @discardableResult
    func syncDueVisits(
        retryFailedNow: Bool = false,
        onChange: @Sendable () async -> Void = {}
    ) async throws -> Report {
        if isRunning {
            rerunRequested = true
            forceRequested = forceRequested || retryFailedNow
            return Report()
        }
        isRunning = true
        defer { isRunning = false }

        var total = Report()
        var force = retryFailedNow
        repeat {
            rerunRequested = false
            let pass = try await runPass(retryFailedNow: force, onChange: onChange)
            force = forceRequested
            forceRequested = false
            total.synced += pass.synced
            total.failed += pass.failed
            total.skippedOffline = pass.skippedOffline
        } while rerunRequested && !total.skippedOffline
        return total
    }

    /// The earliest scheduled retry, if any visit is waiting on one.
    func nextRetryDate() async throws -> Date? {
        try await repository.unsyncedVisits()
            .filter { $0.sync.status == .failed }
            .compactMap(\.sync.nextAttemptAt)
            .min()
    }

    private func runPass(retryFailedNow: Bool, onChange: @Sendable () async -> Void) async throws -> Report {
        var report = Report()
        guard connectivity.isOnline else {
            report.skippedOffline = true
            return report
        }

        let now = clock.now()
        let due = try await repository.unsyncedVisits().filter {
            $0.sync.isDue(at: now) || (retryFailedNow && $0.sync.status == .failed)
        }

        for var visit in due {
            guard connectivity.isOnline else {
                report.skippedOffline = true
                break
            }

            visit.sync.status = .syncing
            try await repository.update(visit)
            await onChange()

            do {
                try await uploader.upload(visit)
                visit.sync = SyncInfo(status: .synced, attemptCount: visit.sync.attemptCount + 1)
                report.synced += 1
            } catch {
                let attempts = visit.sync.attemptCount + 1
                visit.sync = SyncInfo(
                    status: .failed,
                    attemptCount: attempts,
                    nextAttemptAt: clock.now().addingTimeInterval(retryPolicy.delay(afterFailedAttempts: attempts)),
                    lastError: Self.describe(error)
                )
                report.failed += 1
            }
            try await repository.update(visit)
            await onChange()
        }
        return report
    }

    private static func describe(_ error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? "Upload failed"
    }
}
