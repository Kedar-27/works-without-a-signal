import Foundation
import SwiftData

/// SwiftData row for a visit. Kept apart from the domain `Visit` so the
/// domain layer has no persistence imports.
@Model
final class VisitRecord {
    @Attribute(.unique) var id: UUID
    var shopName: String
    var outcomeRaw: String
    var note: String
    var createdAt: Date
    var statusRaw: String
    var attemptCount: Int
    var nextAttemptAt: Date?
    var lastError: String?

    init(_ visit: Visit) {
        id = visit.id
        shopName = visit.shopName
        outcomeRaw = visit.outcome.rawValue
        note = visit.note
        createdAt = visit.createdAt
        statusRaw = visit.sync.status.rawValue
        attemptCount = visit.sync.attemptCount
        nextAttemptAt = visit.sync.nextAttemptAt
        lastError = visit.sync.lastError
    }

    func apply(_ visit: Visit) {
        shopName = visit.shopName
        outcomeRaw = visit.outcome.rawValue
        note = visit.note
        statusRaw = visit.sync.status.rawValue
        attemptCount = visit.sync.attemptCount
        nextAttemptAt = visit.sync.nextAttemptAt
        lastError = visit.sync.lastError
    }

    var domain: Visit {
        Visit(
            id: id,
            shopName: shopName,
            outcome: VisitOutcome(rawValue: outcomeRaw) ?? .followUp,
            note: note,
            createdAt: createdAt,
            sync: SyncInfo(
                status: SyncStatus(rawValue: statusRaw) ?? .pending,
                attemptCount: attemptCount,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError
            )
        )
    }
}
