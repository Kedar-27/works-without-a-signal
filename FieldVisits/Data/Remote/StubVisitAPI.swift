import Foundation

/// A fake server inside the app. It waits like a real request, fails at a
/// configurable rate, and stores visits by id so a retried upload is a no-op.
actor StubVisitAPI: VisitUploading {
    struct Settings: Equatable, Sendable {
        /// 0…1: share of requests that fail.
        var failureRate: Double = 0.25
        var latency: Duration = .milliseconds(1200)
    }

    enum StubError: LocalizedError {
        case serverUnavailable

        var errorDescription: String? { "Server didn’t answer" }
    }

    private(set) var settings: Settings
    private var received: [UUID: Visit] = [:]
    private let random: @Sendable () -> Double

    init(settings: Settings = Settings(), random: @escaping @Sendable () -> Double = { Double.random(in: 0..<1) }) {
        self.settings = settings
        self.random = random
    }

    func update(_ settings: Settings) {
        self.settings = settings
    }

    func upload(_ visit: Visit) async throws {
        try await Task.sleep(for: settings.latency)
        if random() < settings.failureRate {
            throw StubError.serverUnavailable
        }
        received[visit.id] = visit
    }

    var receivedCount: Int { received.count }
}
