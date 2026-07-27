import Foundation

public struct PlayerState: Equatable, Codable, Sendable {
    public var player: Player
    public var hand: [CardID]
    public var bid: Int?
    /// True when the player's bid is a blind nil (scores double nil points).
    public var isBlindNil: Bool
    public var tricksWon: Int

    public init(
        player: Player,
        hand: [CardID] = [],
        bid: Int? = nil,
        isBlindNil: Bool = false,
        tricksWon: Int = 0
    ) {
        self.player = player
        self.hand = hand
        self.bid = bid
        self.isBlindNil = isBlindNil
        self.tricksWon = tricksWon
    }
}
