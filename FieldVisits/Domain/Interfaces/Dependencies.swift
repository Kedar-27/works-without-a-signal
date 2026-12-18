import Foundation

/// Sends one visit to the server. Must be idempotent on `visit.id`.
protocol VisitUploading: Sendable {
    func upload(_ visit: Visit) async throws
}

/// Tells whether the phone can reach the network right now.
protocol ConnectivityProviding: Sendable {
    var isOnline: Bool { get }
    /// Emits the current value, then every change.
    func statusUpdates() -> AsyncStream<Bool>
}

/// The current time, injectable so tests control it.
protocol DateProviding: Sendable {
    func now() -> Date
}

struct SystemClock: DateProviding {
    func now() -> Date { Date() }
}
