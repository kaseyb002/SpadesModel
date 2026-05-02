import Foundation

public enum Suit: String, Equatable, CaseIterable, Codable, Sendable {
    case spades
    case hearts
    case diamonds
    case clubs

    public var displayableName: String {
        switch self {
        case .spades: "Spades"
        case .hearts: "Hearts"
        case .diamonds: "Diamonds"
        case .clubs: "Clubs"
        }
    }

    public var isTrump: Bool {
        self == .spades
    }

    public var logValue: String {
        switch self {
        case .spades: "♠"
        case .hearts: "♥"
        case .diamonds: "♦"
        case .clubs: "♣"
        }
    }
}
