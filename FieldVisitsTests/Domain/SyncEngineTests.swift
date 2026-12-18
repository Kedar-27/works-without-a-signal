import Foundation
import Testing
@testable import FieldVisits

@Suite("Sync engine")
struct SyncEngineTests {
    let clock = FakeClock()
    let connectivity = FakeConnectivity()

    private func makeEngine(repository: InMemoryVisitRepository, uploader: ScriptedUploader) -> SyncEngine {
        SyncEngine(
            repository: repository,
            uploader: uploader,
            connectivity: connectivity,
            clock: clock,
            retryPolicy: .deterministic
        )
    }

    @Test("A pending visit is uploaded and marked synced")
    func uploadsPendingVisit() async throws {
        let visit = Visit.sample()
        let repository = InMemoryVisitRepository([visit])
        let uploader = ScriptedUploader()

        let report = try await makeEngine(repository: repository, uploader: uploader).syncDueVisits()

        #expect(report.synced == 1)
        #expect(await uploader.uploadedIDs == [visit.id])
        let saved = try #require(await repository.visit(visit.id))
        #expect(saved.sync.status == .synced)
        #expect(saved.sync.attemptCount == 1)
    }

    @Test("A failed upload is kept, marked failed and scheduled 2s later")
    func failureSchedulesBackoff() async throws {
        let visit = Visit.sample()
        let repository = InMemoryVisitRepository([visit])
        let uploader = ScriptedUploader(results: [false])

        try await makeEngine(repository: repository, uploader: uploader).syncDueVisits()

        let saved = try #require(await repository.visit(visit.id))
        #expect(saved.sync.status == .failed)
        #expect(saved.sync.attemptCount == 1)
        #expect(saved.sync.nextAttemptAt == clock.now().addingTimeInterval(2))
        #expect(saved.sync.lastError == "Server didn’t answer")
    }

    @Test("Retries with growing backoff until the upload succeeds, always with the same id")
    func retriesUntilSuccess() async throws {
        let visit = Visit.sample()
        let repository = InMemoryVisitRepository([visit])
        let uploader = ScriptedUploader(results: [false, false, true])
        let engine = makeEngine(repository: repository, uploader: uploader)

        try await engine.syncDueVisits()                 // try 1 fails, retry in 2s

        clock.advance(by: 1)
        try await engine.syncDueVisits()                 // not due yet: no upload
        #expect(await uploader.uploadedIDs.count == 1)

        clock.advance(by: 1)
        try await engine.syncDueVisits()                 // try 2 fails, retry in 4s
        #expect(try await engine.nextRetryDate() == clock.now().addingTimeInterval(4))

        clock.advance(by: 4)
        try await engine.syncDueVisits()                 // try 3 succeeds

        let saved = try #require(await repository.visit(visit.id))
        #expect(saved.sync.status == .synced)
        #expect(saved.sync.attemptCount == 3)
        #expect(await uploader.uploadedIDs == [visit.id, visit.id, visit.id])
        #expect(try await engine.nextRetryDate() == nil)
    }

    @Test("Nothing is sent while offline, and the visit stays waiting")
    func offlineDoesNothing() async throws {
        connectivity.isOnline = false
        let visit = Visit.sample()
        let repository = InMemoryVisitRepository([visit])
        let uploader = ScriptedUploader()

        let report = try await makeEngine(repository: repository, uploader: uploader).syncDueVisits()

        #expect(report.skippedOffline)
        #expect(await uploader.uploadedIDs.isEmpty)
        #expect(await repository.visit(visit.id)?.sync.status == .pending)
    }

    @Test("One failing visit doesn't block the others")
    func failureDoesNotBlockQueue() async throws {
        let first = Visit.sample(shop: "Patel Hardware", at: clock.now())
        let second = Visit.sample(shop: "Balaji Medicals", at: clock.now().addingTimeInterval(60))
        let repository = InMemoryVisitRepository([first, second])
        let uploader = ScriptedUploader(results: [false, true])

        let report = try await makeEngine(repository: repository, uploader: uploader).syncDueVisits()

        #expect(report == .init(synced: 1, failed: 1, skippedOffline: false))
        #expect(await repository.visit(first.id)?.sync.status == .failed)
        #expect(await repository.visit(second.id)?.sync.status == .synced)
    }

    @Test("Visits left mid-upload by a crash go back to waiting, then sync")
    func recoversInterruptedSyncs() async throws {
        let stuck = Visit.sample(status: .syncing)
        let repository = InMemoryVisitRepository([stuck])
        let uploader = ScriptedUploader()
        let engine = makeEngine(repository: repository, uploader: uploader)

        try await engine.recoverInterruptedSyncs()
        #expect(await repository.visit(stuck.id)?.sync.status == .pending)

        try await engine.syncDueVisits()
        #expect(await repository.visit(stuck.id)?.sync.status == .synced)
    }

    @Test("Sync now retries a failed visit without waiting for its backoff")
    func manualSyncSkipsBackoff() async throws {
        let visit = Visit.sample()
        let repository = InMemoryVisitRepository([visit])
        let uploader = ScriptedUploader(results: [false, true])
        let engine = makeEngine(repository: repository, uploader: uploader)

        try await engine.syncDueVisits()                         // fails, next try in 2s
        try await engine.syncDueVisits()                         // automatic: still waiting
        #expect(await uploader.uploadedIDs.count == 1)

        try await engine.syncDueVisits(retryFailedNow: true)     // the person asked: try now
        #expect(await repository.visit(visit.id)?.sync.status == .synced)
    }
}
