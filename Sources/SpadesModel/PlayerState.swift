import Foundation

public struct PlayerState: Equatable, Codable, Sendable {
    public var player: Player
    public var hand: [CardID]
    public var bid: Int?
    public var tricksWon: Int

    public init(
        player: Player,
        hand: [CardID] = [],
        bid: Int? = nil,
        tricksWon: Int = 0
    ) {
        self.player = player
        self.hand = hand
        self.bid = bid
        self.tricksWon = tricksWon
    }
}
