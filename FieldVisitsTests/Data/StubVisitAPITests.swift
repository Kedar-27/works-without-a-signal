import Foundation
import Testing
@testable import FieldVisits

@Suite("Stub server and connectivity")
struct StubVisitAPITests {
    @Test("Sending the same visit twice stores it once")
    func idempotentOnID() async throws {
        let api = StubVisitAPI(settings: .init(failureRate: 0, latency: .zero))
        let visit = Visit.sample()

        try await api.upload(visit)
        try await api.upload(visit)

        #expect(await api.receivedCount == 1)
    }

    @Test("Fails when the random draw is under the failure rate")
    func failsAtRate() async throws {
        let api = StubVisitAPI(settings: .init(failureRate: 0.5, latency: .zero), random: { 0.4 })
        await #expect(throws: StubVisitAPI.StubError.self) {
            try await api.upload(.sample())
        }
        #expect(await api.receivedCount == 0)
    }

    @Test("Forcing offline makes the app report no signal")
    func forcedOffline() {
        let connectivity = ConnectivityService()
        connectivity.setForcedOffline(true)
        #expect(connectivity.isOnline == false)
        #expect(connectivity.isForcedOffline)
    }
}
