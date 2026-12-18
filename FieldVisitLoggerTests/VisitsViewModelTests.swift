import XCTest
@testable import FieldVisitLogger

final class VisitsViewModelTests: XCTestCase {
    @MainActor
    func testFailedSynchronizationCanBeRetriedSuccessfully() async throws {
        let repository = InMemoryVisitRepository()
        let syncService = FakeSyncService(
            responses: [
                .failure(message: "Simulated offline failure"),
                .success
            ],
            latencyNanoseconds: 0
        )
        let viewModel = VisitsViewModel(repository: repository, syncService: syncService)
        let visit = Visit(
            id: UUID(),
            shopName: "Corner Market",
            outcome: .interested,
            note: "",
            visitedAt: Date(),
            syncStatus: .pending
        )
        try await repository.save(visit)

        await viewModel.syncVisit(visit)

        let savedAfterFailure = await repository.visit(withID: visit.id)
        let failedVisit = try XCTUnwrap(savedAfterFailure)
        XCTAssertEqual(failedVisit.syncStatus, .failed)
        XCTAssertFalse(viewModel.syncingVisitIDs.contains(visit.id))

        await viewModel.retrySync(failedVisit)

        let savedAfterRetry = await repository.visit(withID: visit.id)
        let syncedVisit = try XCTUnwrap(savedAfterRetry)
        XCTAssertEqual(syncedVisit.syncStatus, .synced)
        XCTAssertFalse(viewModel.syncingVisitIDs.contains(visit.id))
    }
}

private actor InMemoryVisitRepository: VisitRepository {
    private var visits: [UUID: Visit] = [:]

    func save(_ visit: Visit) async throws {
        visits[visit.id] = visit
    }

    func fetchVisits(for date: Date) async throws -> [Visit] {
        visits.values.filter { Calendar.current.isDate($0.visitedAt, inSameDayAs: date) }
    }

    func updateSyncStatus(for id: UUID, to status: SyncStatus) async throws {
        guard var visit = visits[id] else {
            throw InMemoryVisitRepositoryError.visitNotFound(id)
        }

        visit.syncStatus = status
        visits[id] = visit
    }

    func visit(withID id: UUID) -> Visit? {
        visits[id]
    }
}

private enum InMemoryVisitRepositoryError: Error {
    case visitNotFound(UUID)
}
