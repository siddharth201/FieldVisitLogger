import Foundation

actor FakeSyncService: SyncService {
    enum Response: Sendable {
        case success
        case failure(message: String)
    }

    private let responses: [Response]
    let latencyNanoseconds: UInt64
    private var nextResponseIndex = 0

    init(
        responses: [Response] = [],
        latencyNanoseconds: UInt64 = 500_000_000
    ) {
        self.responses = responses
        self.latencyNanoseconds = latencyNanoseconds
    }

    func synchronize(_ visit: Visit) async throws {
        let response: Response
        if nextResponseIndex < responses.count {
            response = responses[nextResponseIndex]
            nextResponseIndex += 1
        } else {
            response = .success
        }

        try await Task.sleep(nanoseconds: latencyNanoseconds)

        switch response {
        case .success:
            return
        case .failure(let message):
            throw FakeSyncServiceError.synchronizationFailed(message)
        }
    }
}

enum FakeSyncServiceError: LocalizedError, Sendable {
    case synchronizationFailed(String)

    var errorDescription: String? {
        switch self {
        case .synchronizationFailed(let message):
            return "Fake synchronization failed: \(message)"
        }
    }
}
