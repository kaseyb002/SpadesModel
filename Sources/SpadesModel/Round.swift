import Foundation

public struct Round: Equatable, Codable, Sendable {
    // MARK: - Constants

    public static let maxLogActions: Int = 100

    // MARK: - Initialized Properties

    public let id: String
    public let started: Date
    public let ruleOptions: RuleOptions
    public let mode: GameMode

    // MARK: - Game State

    public internal(set) var state: State
    public internal(set) var cardsMap: [CardID: Card]
    public internal(set) var playerStates: [PlayerState]
    public internal(set) var partnerships: [Partnership]
    public internal(set) var dealerIndex: Int
    public internal(set) var currentTrick: [TrickPlay]
    public internal(set) var completedTricks: [CompletedTrick]
    public internal(set) var spadesBroken: Bool

    // MARK: - Results

    public internal(set) var log: Log
    public internal(set) var ended: Date?

    // MARK: - Trick Play

    public struct TrickPlay: Equatable, Codable, Sendable {
        public let playerID: PlayerID
        public let cardID: CardID

        public init(playerID: PlayerID, cardID: CardID) {
            self.playerID = playerID
            self.cardID = cardID
        }

        public enum CodingKeys: String, CodingKey {
            case playerID = "playerId"
            case cardID = "cardId"
        }
    }

    // MARK: - Completed Trick

    public struct CompletedTrick: Equatable, Codable, Sendable {
        public let plays: [TrickPlay]
        public let winnerID: PlayerID
        public let leadSuit: Suit

        public init(plays: [TrickPlay], winnerID: PlayerID, leadSuit: Suit) {
            self.plays = plays
            self.winnerID = winnerID
            self.leadSuit = leadSuit
        }

        public enum CodingKeys: String, CodingKey {
            case plays
            case winnerID = "winnerId"
            case leadSuit
        }
    }

    // MARK: - State

    public enum State: Equatable, Codable, Sendable {
        // `playerId` (not `playerID`): convertFromSnakeCase maps player_id → playerId.
        case bidding(playerId: PlayerID)
        case playing(playerId: PlayerID)
        case handComplete
        case gameComplete(winner: GameWinner)

        public var logValue: String {
            switch self {
            case .bidding(let id):
                "Waiting for \(id) to bid"
            case .playing(let id):
                "Waiting for \(id) to play"
            case .handComplete:
                "Hand complete"
            case .gameComplete(let winner):
                "\(winner) won the game."
            }
        }
    }
}
