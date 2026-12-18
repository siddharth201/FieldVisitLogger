import Foundation

enum VisitOutcome: String, Codable, CaseIterable, Sendable {
    case orderPlaced
    case followUpNeeded
    case noDecision
    case shopClosed
    case interested

    var title: String {
        switch self {
        case .orderPlaced:
            return "Order Placed"
        case .followUpNeeded:
            return "Follow-up Needed"
        case .noDecision:
            return "No Decision"
        case .shopClosed:
            return "Shop Closed"
        case .interested:
            return "Interested"
        }
    }
}
