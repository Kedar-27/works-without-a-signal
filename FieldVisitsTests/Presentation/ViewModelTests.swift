import Foundation
import Testing
@testable import FieldVisits

@MainActor
@Suite("View models")
struct ViewModelTests {
    let clock = FakeClock()

    @Test("Today's summary counts each sync state")
    func todaySummary() async throws {
        let repository = InMemoryVisitRepository([
            .sample(shop: "A", at: clock.now(), status: .synced),
            .sample(shop: "B", at: clock.now(), status: .synced),
            .sample(shop: "C", at: clock.now(), status: .failed),
            .sample(shop: "D", at: clock.now(), status: .pending)
        ])
        let viewModel = TodayViewModel(fetchToday: FetchTodayVisitsUseCase(repository: repository, clock: clock))

        await viewModel.load()

        #expect(viewModel.visitCountText == "4 visits today")
        #expect(viewModel.summary == "2 synced · 1 waiting · 1 will retry")
        #expect(viewModel.unsentCount == 2)
    }

    @Test("Save is off until there is a shop name, then saves and reports back")
    func logVisitSave() async throws {
        let repository = InMemoryVisitRepository()
        let savedCallbacks = Counter()
        let viewModel = LogVisitViewModel(logVisit: LogVisitUseCase(repository: repository, clock: clock)) {
            savedCallbacks.value += 1
        }

        #expect(viewModel.canSave == false)
        viewModel.shopName = "   "
        #expect(viewModel.canSave == false)

        viewModel.shopName = "Balaji Medicals"
        viewModel.outcome = .notInterested
        #expect(viewModel.canSave)
        #expect(await viewModel.save())

        #expect(savedCallbacks.value == 1)
        let saved = try await repository.unsyncedVisits()
        #expect(saved.map(\.shopName) == ["Balaji Medicals"])
        #expect(saved.first?.outcome == .notInterested)
    }

    @Test("Failed rows say why and when the next try is")
    func retryCountdownText() {
        let now = clock.now()
        let sync = SyncInfo(status: .failed, attemptCount: 2, nextAttemptAt: now.addingTimeInterval(24), lastError: "Server didn’t answer")
        #expect(RetryCountdown.text(for: sync, at: now) == "Server didn’t answer · retrying in 24s (try 3)")

        let later = SyncInfo(status: .failed, attemptCount: 8, nextAttemptAt: now.addingTimeInterval(250), lastError: nil)
        #expect(RetryCountdown.text(for: later, at: now) == "Upload failed · retrying in 5 min (try 9)")

        #expect(RetryCountdown.text(for: sync, at: now.addingTimeInterval(30)) == "Server didn’t answer · retrying now (try 3)")
    }
}

@MainActor
private final class Counter {
    var value = 0
}
