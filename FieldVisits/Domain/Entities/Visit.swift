import Foundation

/// A single shop visit logged by a field agent.
///
/// `id` is generated on the phone and doubles as the idempotency key sent
/// to the server, so retrying an upload can never create a duplicate.
struct Visit: Identifiable, Equatable, Sendable {
    let id: UUID
    var shopName: String
    var outcome: VisitOutcome
    var note: String
    let createdAt: Date
    var sync: SyncInfo

    init(
        id: UUID = UUID(),
        shopName: String,
        outcome: VisitOutcome,
        note: String,
        createdAt: Date,
        sync: SyncInfo = SyncInfo()
    ) {
        self.id = id
        self.shopName = shopName
        self.outcome = outcome
        self.note = note
        self.createdAt = createdAt
        self.sync = sync
    }
}

/// What happened at the shop.
enum VisitOutcome: String, CaseIterable, Codable, Sendable {
    case orderPlaced
    case followUp
    case notInterested
    case shopClosed

    var title: String {
        switch self {
        case .orderPlaced: "Order placed"
        case .followUp: "Follow-up"
        case .notInterested: "Not interested"
        case .shopClosed: "Shop closed"
        }
    }
}
