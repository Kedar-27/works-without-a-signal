import Foundation
import Testing
@testable import FieldVisits

@Suite("Retry policy")
struct RetryPolicyTests {
    @Test("Doubles from 2s and caps at 5 minutes", arguments: [
        (1, 2.0), (2, 4.0), (3, 8.0), (8, 256.0), (9, 300.0), (50, 300.0)
    ])
    func backoff(attempts: Int, expected: TimeInterval) {
        #expect(RetryPolicy.deterministic.delay(afterFailedAttempts: attempts) == expected)
    }

    @Test("Jitter stays within ±20%")
    func jitterBounds() {
        let policy = RetryPolicy()
        for _ in 0..<200 {
            let delay = policy.delay(afterFailedAttempts: 3)
            #expect((6.4...9.6).contains(delay))
        }
    }
}
