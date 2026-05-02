import Foundation

extension PlayerState {
    public static func fake(
        player: Player = .fake(),
        hand: [CardID] = [],
        bid: Int? = nil,
        tricksWon: Int = 0
    ) -> PlayerState {
        .init(
            player: player,
            hand: hand,
            bid: bid,
            tricksWon: tricksWon
        )
    }
}
