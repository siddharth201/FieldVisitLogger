import Foundation
import Observation

@MainActor
@Observable
final class VisitsViewModel {
    private(set) var visits: [Visit] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var syncingVisitIDs: Set<UUID> = []

    private let repository: any VisitRepository
    private let syncService: any SyncService

    init(repository: any VisitRepository, syncService: any SyncService) {
        self.repository = repository
        self.syncService = syncService
    }

    func loadVisits() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        await refreshVisits()
    }

    @discardableResult
    func addVisit(shopName: String, outcome: VisitOutcome, note: String) async -> Bool {
        errorMessage = nil

        let trimmedShopName = shopName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedShopName.isEmpty else {
            errorMessage = "Shop name is required."
            return false
        }

        let visit = Visit(
            id: UUID(),
            shopName: trimmedShopName,
            outcome: outcome,
            note: note,
            visitedAt: Date(),
            syncStatus: .pending
        )

        do {
            try await repository.save(visit)
        } catch {
            errorMessage = "Could not save the visit: \(error.localizedDescription)"
            return false
        }

        await refreshVisits()

        // Launch synchronization only after the visit has been saved locally.
        Task { await syncVisit(visit) }
        return true
    }

    func syncVisit(_ visit: Visit) async {
        guard visit.syncStatus == .pending || visit.syncStatus == .failed else { return }
        guard !syncingVisitIDs.contains(visit.id) else { return }

        // The check and insertion happen on MainActor without suspension, so a
        // second request for this ID cannot begin before the ID is recorded.
        syncingVisitIDs.insert(visit.id)
        defer { syncingVisitIDs.remove(visit.id) }

        do {
            try await syncService.synchronize(visit)
            do {
                try await repository.updateSyncStatus(for: visit.id, to: .synced)
            } catch {
                errorMessage = "Visit synchronized, but its status could not be saved: \(error.localizedDescription)"
            }
        } catch let synchronizationError {
            do {
                try await repository.updateSyncStatus(for: visit.id, to: .failed)
                errorMessage = "Synchronization failed: \(synchronizationError.localizedDescription)"
            } catch let persistenceError {
                errorMessage = "Synchronization failed: \(synchronizationError.localizedDescription). Could not save the failed status: \(persistenceError.localizedDescription)"
            }
        }

        await refreshVisits()
    }

    func retrySync(_ visit: Visit) async {
        guard visit.syncStatus == .failed || visit.syncStatus == .pending else { return }
        errorMessage = nil
        await syncVisit(visit)
    }

    private func refreshVisits() async {
        do {
            visits = try await repository.fetchVisits(for: Date())
        } catch {
            if errorMessage == nil {
                errorMessage = "Could not refresh today's visits: \(error.localizedDescription)"
            }
        }
    }
}
