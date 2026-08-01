import Foundation

extension Round {
    public struct Log: Equatable, Codable, Sendable {
        public var actions: [PlayerAction] = []

        public struct PlayerAction: Equatable, Codable, Sendable {
            public let playerID: PlayerID
            public let decision: Decision
            public let timestamp: Date

            public enum Decision: Equatable, Codable, Sendable {
                case placedBid(amount: Int)
                case placedBlindNil
                case playedCard(cardId: CardID)
                case wonTrick(trickNumber: Int)
                case scoredPoints(earned: Int, newScore: Int)
                case bagPenalty(bags: Int, penalty: Int)
                case partnershipScored(partnershipId: PartnershipID, earned: Int, newScore: Int)
                case partnershipBagPenalty(partnershipId: PartnershipID, bags: Int, penalty: Int)
                case gameWon(winner: GameWinner, finalScore: Int)

                public enum CodingKeys: String, CodingKey {
                    case placedBid
                    case placedBlindNil
                    case playedCard
                    case wonTrick
                    case scoredPoints
                    case bagPenalty
                    case partnershipScored
                    case partnershipBagPenalty
                    case gameWon
                }
            }

            public enum CodingKeys: String, CodingKey {
                case playerID = "playerId"
                case decision
                case timestamp
            }

            public init(
                playerID: PlayerID,
                decision: Decision,
                timestamp: Date = .now
            ) {
                self.playerID = playerID
                self.decision = decision
                self.timestamp = timestamp
            }
        }

        public init(actions: [PlayerAction] = []) {
            self.actions = actions
        }

        public mutating func addAction(_ action: PlayerAction) {
            actions.append(action)
            if actions.count > Round.maxLogActions {
                actions.removeFirst(actions.count - Round.maxLogActions)
            }
        }
    }
}
