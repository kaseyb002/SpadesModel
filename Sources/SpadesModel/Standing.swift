import Foundation

public struct Standing: Equatable, Codable, Sendable, Identifiable {
    public enum Competitor: Equatable, Codable, Sendable {
        case player(PlayerID)
        case partnership(PartnershipID)
    }

    public let competitor: Competitor
    public let score: Int
    public let bags: Int

    public var id: String {
        switch competitor {
        case .player(let id): "player:\(id)"
        case .partnership(let id): "partnership:\(id)"
        }
    }
}
