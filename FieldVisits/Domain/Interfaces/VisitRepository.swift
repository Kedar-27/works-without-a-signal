import Foundation

/// Local storage for visits. The phone is the source of truth.
protocol VisitRepository: Sendable {
    func add(_ visit: Visit) async throws
    func update(_ visit: Visit) async throws
    /// Visits created in `[start, end)`, newest first.
    func visits(createdFrom start: Date, to end: Date) async throws -> [Visit]
    /// Every visit that is not `.synced` yet, oldest first.
    func unsyncedVisits() async throws -> [Visit]
}
