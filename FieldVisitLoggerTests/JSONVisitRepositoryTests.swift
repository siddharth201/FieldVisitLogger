import XCTest
@testable import FieldVisitLogger

final class JSONVisitRepositoryTests: XCTestCase {
    func testSavePersistsVisitAcrossRepositoryInstances() async throws {
        let directoryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("FieldVisitLoggerTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )
        defer { try? FileManager.default.removeItem(at: directoryURL) }

        let fileURL = directoryURL.appendingPathComponent("visits.json")
        let visit = Visit(
            id: UUID(),
            shopName: "Corner Market",
            outcome: .interested,
            note: "Asked for a follow-up next week.",
            visitedAt: Date(),
            syncStatus: .pending
        )

        let firstRepository = try JSONVisitRepository(fileURL: fileURL)
        try await firstRepository.save(visit)

        let secondRepository = try JSONVisitRepository(fileURL: fileURL)
        let fetchedVisits = try await secondRepository.fetchVisits(for: visit.visitedAt)

        let fetchedVisit = try XCTUnwrap(fetchedVisits.first { $0.id == visit.id })
        XCTAssertEqual(fetchedVisit.id, visit.id)
        XCTAssertEqual(fetchedVisit.shopName, visit.shopName)
        XCTAssertEqual(fetchedVisit.outcome, visit.outcome)
        XCTAssertEqual(fetchedVisit.note, visit.note)
        XCTAssertEqual(fetchedVisit.visitedAt, visit.visitedAt)
        XCTAssertEqual(fetchedVisit.syncStatus, visit.syncStatus)
    }
}
