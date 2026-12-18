import Foundation
import SwiftData

/// `VisitRepository` backed by SwiftData. Every write is saved to disk
/// before it returns, so a visit survives the app being killed right after.
@ModelActor
actor SwiftDataVisitRepository: VisitRepository {
    enum RepositoryError: Error {
        case notFound(UUID)
    }

    func add(_ visit: Visit) async throws {
        modelContext.insert(VisitRecord(visit))
        try modelContext.save()
    }

    func update(_ visit: Visit) async throws {
        let id = visit.id
        var descriptor = FetchDescriptor<VisitRecord>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let record = try modelContext.fetch(descriptor).first else {
            throw RepositoryError.notFound(id)
        }
        record.apply(visit)
        try modelContext.save()
    }

    func visits(createdFrom start: Date, to end: Date) async throws -> [Visit] {
        let descriptor = FetchDescriptor<VisitRecord>(
            predicate: #Predicate { $0.createdAt >= start && $0.createdAt < end },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map(\.domain)
    }

    func unsyncedVisits() async throws -> [Visit] {
        let synced = SyncStatus.synced.rawValue
        let descriptor = FetchDescriptor<VisitRecord>(
            predicate: #Predicate { $0.statusRaw != synced },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return try modelContext.fetch(descriptor).map(\.domain)
    }
}

enum VisitStore {
    /// The app's on-disk store, or an in-memory / custom-location one for tests.
    static func makeContainer(inMemory: Bool = false, url: URL? = nil) throws -> ModelContainer {
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        } else if let url {
            configuration = ModelConfiguration(url: url)
        } else {
            configuration = ModelConfiguration("Visits")
        }
        return try ModelContainer(for: VisitRecord.self, configurations: configuration)
    }
}
