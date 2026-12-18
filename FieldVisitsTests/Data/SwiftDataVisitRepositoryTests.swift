import Foundation
import SwiftData
import Testing
@testable import FieldVisits

@Suite("SwiftData repository")
struct SwiftDataVisitRepositoryTests {
    @Test("Visits are still there after the store is reopened, as after an app restart")
    func survivesRestart() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "Visits.store")

        let visit = Visit.sample(shop: "Lakshmi Mobile Centre")
        do {
            let repository = SwiftDataVisitRepository(modelContainer: try VisitStore.makeContainer(url: url))
            try await repository.add(visit)
        }

        let reopened = SwiftDataVisitRepository(modelContainer: try VisitStore.makeContainer(url: url))
        let unsynced = try await reopened.unsyncedVisits()
        #expect(unsynced == [visit])
    }

    @Test("Updates are saved, and synced visits leave the outbox")
    func updateAndOutbox() async throws {
        let repository = SwiftDataVisitRepository(modelContainer: try VisitStore.makeContainer(inMemory: true))
        let older = Visit.sample(shop: "Older", at: Date(timeIntervalSince1970: 1_000))
        var newer = Visit.sample(shop: "Newer", at: Date(timeIntervalSince1970: 2_000))
        try await repository.add(newer)
        try await repository.add(older)

        #expect(try await repository.unsyncedVisits().map(\.shopName) == ["Older", "Newer"])

        newer.sync = SyncInfo(status: .synced, attemptCount: 1)
        try await repository.update(newer)

        #expect(try await repository.unsyncedVisits().map(\.shopName) == ["Older"])
        let all = try await repository.visits(createdFrom: .distantPast, to: .distantFuture)
        #expect(all.map(\.shopName) == ["Newer", "Older"])
        #expect(all.first?.sync == SyncInfo(status: .synced, attemptCount: 1))
    }
}
