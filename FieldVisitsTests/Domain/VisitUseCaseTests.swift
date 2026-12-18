import Foundation
import Testing
@testable import FieldVisits

@Suite("Logging and listing visits")
struct VisitUseCaseTests {
    let clock = FakeClock()

    @Test("A new visit is trimmed and saved as waiting to sync")
    func logsVisit() async throws {
        let repository = InMemoryVisitRepository()
        let useCase = LogVisitUseCase(repository: repository, clock: clock)

        let visit = try await useCase.execute(shopName: "  Ganesh Tea Stall ", outcome: .followUp, note: " Call at 11 \n")

        let saved = try #require(await repository.visit(visit.id))
        #expect(saved.shopName == "Ganesh Tea Stall")
        #expect(saved.note == "Call at 11")
        #expect(saved.createdAt == clock.now())
        #expect(saved.sync.status == .pending)
    }

    @Test("A blank shop name is rejected", arguments: ["", "   ", "\n"])
    func rejectsBlankShopName(name: String) async throws {
        let useCase = LogVisitUseCase(repository: InMemoryVisitRepository(), clock: clock)
        await #expect(throws: LogVisitUseCase.ValidationError.emptyShopName) {
            try await useCase.execute(shopName: name, outcome: .orderPlaced, note: "")
        }
    }

    @Test("Today's list shows only today, newest first, and counts older unsynced visits")
    func todaysVisits() async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let startOfToday = calendar.startOfDay(for: clock.now())

        let morning = Visit.sample(shop: "Morning", at: startOfToday.addingTimeInterval(9 * 3600), status: .synced)
        let noon = Visit.sample(shop: "Noon", at: startOfToday.addingTimeInterval(12 * 3600))
        let yesterdayUnsynced = Visit.sample(shop: "Yesterday", at: startOfToday.addingTimeInterval(-3600))
        let yesterdaySynced = Visit.sample(shop: "Old", at: startOfToday.addingTimeInterval(-7200), status: .synced)
        let repository = InMemoryVisitRepository([morning, noon, yesterdayUnsynced, yesterdaySynced])

        let result = try await FetchTodayVisitsUseCase(repository: repository, clock: clock, calendar: calendar).execute()

        #expect(result.visits.map(\.shopName) == ["Noon", "Morning"])
        #expect(result.olderUnsyncedCount == 1)
    }
}
