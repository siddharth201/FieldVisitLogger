import Foundation

protocol SyncService: Sendable {
    func synchronize(_ visit: Visit) async throws
}
