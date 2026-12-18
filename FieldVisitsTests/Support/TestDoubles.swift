import Foundation
@testable import FieldVisits

/// A clock the test moves by hand.
final class FakeClock: DateProviding, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    init(_ start: Date = Date(timeIntervalSince1970: 1_800_000_000)) { current = start }

    func now() -> Date { lock.withLock { current } }
    func advance(by seconds: TimeInterval) { lock.withLock { current += seconds } }
}

/// Connectivity the test switches on and off.
final class FakeConnectivity: ConnectivityProviding, @unchecked Sendable {
    private let lock = NSLock()
    private var online: Bool

    init(online: Bool = true) { self.online = online }

    var isOnline: Bool {
        get { lock.withLock { online } }
        set { lock.withLock { online = newValue } }
    }

    func statusUpdates() -> AsyncStream<Bool> {
        AsyncStream { $0.yield(isOnline); $0.finish() }
    }
}

struct FakeUploadError: LocalizedError {
    var errorDescription: String? { "Server didn’t answer" }
}

/// Uploader that follows a script of results, then succeeds.
actor ScriptedUploader: VisitUploading {
    private var script: [Bool]
    private(set) var uploadedIDs: [UUID] = []

    /// `results`: true = success, false = failure, consumed in order.
    init(results: [Bool] = []) { script = results }

    func upload(_ visit: Visit) async throws {
        uploadedIDs.append(visit.id)
        let succeeds = script.isEmpty ? true : script.removeFirst()
        if !succeeds { throw FakeUploadError() }
    }
}

/// Repository kept in memory, with the same ordering rules as the real one.
actor InMemoryVisitRepository: VisitRepository {
    private var storage: [UUID: Visit] = [:]

    init(_ visits: [Visit] = []) {
        for visit in visits { storage[visit.id] = visit }
    }

    func add(_ visit: Visit) async throws { storage[visit.id] = visit }
    func update(_ visit: Visit) async throws { storage[visit.id] = visit }

    func visits(createdFrom start: Date, to end: Date) async throws -> [Visit] {
        storage.values
            .filter { $0.createdAt >= start && $0.createdAt < end }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func unsyncedVisits() async throws -> [Visit] {
        storage.values
            .filter { $0.sync.status != .synced }
            .sorted { $0.createdAt < $1.createdAt }
    }

    func visit(_ id: UUID) -> Visit? { storage[id] }
}

extension Visit {
    static func sample(
        shop: String = "Sharma General Store",
        at date: Date = Date(timeIntervalSince1970: 1_800_000_000),
        status: SyncStatus = .pending
    ) -> Visit {
        Visit(shopName: shop, outcome: .orderPlaced, note: "", createdAt: date, sync: SyncInfo(status: status))
    }
}
