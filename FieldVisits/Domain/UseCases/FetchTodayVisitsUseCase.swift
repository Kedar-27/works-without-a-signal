import Foundation

/// Today's visits plus how many older visits still haven't synced, so the
/// list never hides unsent work from yesterday.
struct FetchTodayVisitsUseCase: Sendable {
    struct Result: Equatable, Sendable {
        var visits: [Visit]
        var olderUnsyncedCount: Int
    }

    let repository: VisitRepository
    let clock: DateProviding
    var calendar: Calendar = .current

    func execute() async throws -> Result {
        let start = calendar.startOfDay(for: clock.now())
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return Result(visits: [], olderUnsyncedCount: 0)
        }
        let visits = try await repository.visits(createdFrom: start, to: end)
        let older = try await repository.unsyncedVisits().filter { $0.createdAt < start }.count
        return Result(visits: visits, olderUnsyncedCount: older)
    }
}
