import Foundation

protocol VisitRepository: Sendable {
    func save(_ visit: Visit) async throws
    func fetchVisits(for date: Date) async throws -> [Visit]
    func updateSyncStatus(for id: UUID, to status: SyncStatus) async throws
}
