import Foundation

public enum GameMode: String, Equatable, Codable, Sendable {
    case cutthroat
    case partnership

    public init(playerCount: Int) throws {
        switch playerCount {
        case 3: self = .cutthroat
        case 4: self = .partnership
        case ..<3: throw SpadesModelError.notEnoughPlayers
        default: throw SpadesModelError.tooManyPlayers
        }
    }
}
