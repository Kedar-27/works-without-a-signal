import Foundation

/// Where a visit is in its journey to the server.
enum SyncStatus: String, Codable, Sendable {
    /// Saved on the phone, never tried or waiting for signal.
    case pending
    /// An upload is in flight.
    case syncing
    /// The server confirmed it. Final.
    case synced
    /// The last upload failed; another try is scheduled for `nextAttemptAt`.
    case failed
}

/// Sync bookkeeping kept next to each visit (the "outbox" fields).
struct SyncInfo: Equatable, Sendable {
    var status: SyncStatus = .pending
    var attemptCount: Int = 0
    var nextAttemptAt: Date?
    var lastError: String?

    /// Whether the sync engine should try this visit at `now`.
    func isDue(at now: Date) -> Bool {
        switch status {
        case .pending:
            return true
        case .failed:
            return (nextAttemptAt ?? .distantPast) <= now
        case .syncing, .synced:
            return false
        }
    }
}
