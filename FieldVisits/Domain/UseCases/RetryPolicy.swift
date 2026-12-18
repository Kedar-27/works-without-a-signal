import Foundation

/// Exponential backoff: 2s, 4s, 8s … capped at 5 minutes, with jitter so a
/// fleet of phones coming back online doesn't hit the server in lockstep.
struct RetryPolicy: Sendable {
    var baseDelay: TimeInterval = 2
    var maxDelay: TimeInterval = 300
    /// Multiplier applied to each delay. Defaults to ±20% random jitter.
    var jitter: @Sendable () -> Double = { Double.random(in: 0.8...1.2) }

    /// Delay before the next try, given how many attempts have failed so far (1-based).
    func delay(afterFailedAttempts attempts: Int) -> TimeInterval {
        let exponent = max(0, attempts - 1)
        let raw = baseDelay * pow(2, Double(min(exponent, 30)))
        return min(maxDelay, raw) * jitter()
    }

    /// A policy without jitter, for predictable tests.
    static let deterministic = RetryPolicy(jitter: { 1 })
}
