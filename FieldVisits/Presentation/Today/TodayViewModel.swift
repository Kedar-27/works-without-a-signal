import Foundation
import Observation

@MainActor
@Observable
final class TodayViewModel {
    private(set) var visits: [Visit] = []
    private(set) var olderUnsyncedCount = 0
    private(set) var loadError: String?
    private(set) var hasLoaded = false

    private let fetchToday: FetchTodayVisitsUseCase

    init(fetchToday: FetchTodayVisitsUseCase) {
        self.fetchToday = fetchToday
    }

    func load() async {
        do {
            let result = try await fetchToday.execute()
            visits = result.visits
            olderUnsyncedCount = result.olderUnsyncedCount
            loadError = nil
        } catch {
            loadError = "Couldn’t read saved visits."
        }
        hasLoaded = true
    }

    /// Visits not confirmed by the server yet, today's and older.
    var unsentCount: Int {
        visits.filter { $0.sync.status != .synced }.count + olderUnsyncedCount
    }

    /// e.g. "3 synced · 1 syncing · 1 will retry"
    var summary: String {
        func count(_ status: SyncStatus) -> Int { visits.filter { $0.sync.status == status }.count }
        let parts: [(Int, String)] = [
            (count(.synced), "synced"),
            (count(.syncing), "syncing"),
            (count(.pending), "waiting"),
            (count(.failed), "will retry")
        ]
        let text = parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: " · ")
        return text.isEmpty ? "Nothing logged yet" : text
    }

    var visitCountText: String {
        visits.count == 1 ? "1 visit today" : "\(visits.count) visits today"
    }
}
