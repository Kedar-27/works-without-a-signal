import Foundation
import Observation

@MainActor
@Observable
final class LogVisitViewModel {
    var shopName = ""
    var outcome: VisitOutcome = .orderPlaced
    var note = ""
    private(set) var isSaving = false
    private(set) var errorMessage: String?

    private let logVisit: LogVisitUseCase
    private let onSaved: @MainActor () -> Void

    init(logVisit: LogVisitUseCase, onSaved: @escaping @MainActor () -> Void) {
        self.logVisit = logVisit
        self.onSaved = onSaved
    }

    var canSave: Bool {
        !isSaving && !shopName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Saves on the phone. Returns true when the sheet can close.
    func save() async -> Bool {
        guard canSave else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            try await logVisit.execute(shopName: shopName, outcome: outcome, note: note)
            errorMessage = nil
            onSaved()
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn’t save the visit. Try again."
            return false
        }
    }
}
