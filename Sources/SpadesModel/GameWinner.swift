import Foundation

public enum GameWinner: Equatable, Codable, Sendable {
    case player(PlayerID)
    case partnership(PartnershipID)
}
