import Foundation

struct Visit: Codable, Identifiable, Sendable {
    var id: UUID
    var shopName: String
    var outcome: VisitOutcome
    var note: String
    var visitedAt: Date
    var syncStatus: SyncStatus
}
