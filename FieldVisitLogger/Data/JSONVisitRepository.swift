import Foundation

actor JSONVisitRepository: VisitRepository {
    private let fileURL: URL

    init(fileURL: URL? = nil) throws {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let applicationSupportURL: URL
            do {
                applicationSupportURL = try FileManager.default.url(
                    for: .applicationSupportDirectory,
                    in: .userDomainMask,
                    appropriateFor: nil,
                    create: true
                )
            } catch {
                throw JSONVisitRepositoryError.applicationSupportDirectoryUnavailable(error)
            }

            self.fileURL = applicationSupportURL
                .appendingPathComponent("FieldVisitLogger", isDirectory: true)
                .appendingPathComponent("visits.json", isDirectory: false)
        }
    }

    func save(_ visit: Visit) async throws {
        var visits = try loadVisits()

        if let existingIndex = visits.firstIndex(where: { $0.id == visit.id }) {
            visits[existingIndex] = visit
        } else {
            visits.append(visit)
        }

        try writeVisits(visits)
    }

    func fetchVisits(for date: Date) async throws -> [Visit] {
        let visits = try loadVisits()
        return visits.filter { Calendar.current.isDate($0.visitedAt, inSameDayAs: date) }
    }

    func updateSyncStatus(for id: UUID, to status: SyncStatus) async throws {
        var visits = try loadVisits()

        guard let visitIndex = visits.firstIndex(where: { $0.id == id }) else {
            throw JSONVisitRepositoryError.visitNotFound(id)
        }

        visits[visitIndex].syncStatus = status
        try writeVisits(visits)
    }

    private func loadVisits() throws -> [Visit] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return []
        }

        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch {
            throw JSONVisitRepositoryError.readFailed(error)
        }

        do {
            return try JSONDecoder().decode([Visit].self, from: data)
        } catch {
            throw JSONVisitRepositoryError.decodingFailed(error)
        }
    }

    private func writeVisits(_ visits: [Visit]) throws {
        let directoryURL = fileURL.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(
                at: directoryURL,
                withIntermediateDirectories: true
            )
        } catch {
            throw JSONVisitRepositoryError.directoryCreationFailed(error)
        }

        let data: Data
        do {
            data = try JSONEncoder().encode(visits)
        } catch {
            throw JSONVisitRepositoryError.encodingFailed(error)
        }

        do {
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw JSONVisitRepositoryError.writeFailed(error)
        }
    }
}

enum JSONVisitRepositoryError: LocalizedError {
    case applicationSupportDirectoryUnavailable(Error)
    case directoryCreationFailed(Error)
    case readFailed(Error)
    case decodingFailed(Error)
    case encodingFailed(Error)
    case writeFailed(Error)
    case visitNotFound(UUID)

    var errorDescription: String? {
        switch self {
        case .applicationSupportDirectoryUnavailable(let error):
            return "Could not locate the Application Support directory: \(error.localizedDescription)"
        case .directoryCreationFailed(let error):
            return "Could not create the visits storage directory: \(error.localizedDescription)"
        case .readFailed(let error):
            return "Could not read saved visits: \(error.localizedDescription)"
        case .decodingFailed(let error):
            return "Could not decode saved visits: \(error.localizedDescription)"
        case .encodingFailed(let error):
            return "Could not encode visits for storage: \(error.localizedDescription)"
        case .writeFailed(let error):
            return "Could not save visits: \(error.localizedDescription)"
        case .visitNotFound(let id):
            return "Could not update sync status because visit \(id) was not found."
        }
    }
}
