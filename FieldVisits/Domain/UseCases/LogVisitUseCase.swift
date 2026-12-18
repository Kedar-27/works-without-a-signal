import Foundation

/// Validates and saves a new visit on the phone. Never touches the network.
struct LogVisitUseCase: Sendable {
    enum ValidationError: Error, Equatable, LocalizedError {
        case emptyShopName

        var errorDescription: String? {
            switch self {
            case .emptyShopName: "Enter the shop name."
            }
        }
    }

    let repository: VisitRepository
    let clock: DateProviding

    @discardableResult
    func execute(shopName: String, outcome: VisitOutcome, note: String) async throws -> Visit {
        let name = shopName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw ValidationError.emptyShopName }

        let visit = Visit(
            shopName: name,
            outcome: outcome,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: clock.now()
        )
        try await repository.add(visit)
        return visit
    }
}
