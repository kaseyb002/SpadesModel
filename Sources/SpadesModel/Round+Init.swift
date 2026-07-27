import Foundation

extension Round {
    public init(
        id: String = UUID().uuidString,
        started: Date = .now,
        ruleOptions: RuleOptions = .classic,
        players: [Player],
        cookedDeck: [Card]? = nil,
        dealerIndex: Int = 0
    ) throws {
        guard players.count >= 2 else {
            throw SpadesModelError.notEnoughPlayers
        }
        guard players.count <= 6 else {
            throw SpadesModelError.tooManyPlayers
        }

        self.id = id
        self.started = started
        self.ruleOptions = ruleOptions
        self.dealerIndex = dealerIndex
        self.spadesBroken = false
        self.currentTrick = []
        self.completedTricks = []
        self.log = .init()
        self.ended = nil

        let allCards: [Card]
        if let cookedDeck {
            allCards = cookedDeck
        } else {
            allCards = [Card].deck(for: players.count).shuffled()
        }

        self.cardsMap = Dictionary(uniqueKeysWithValues: allCards.map { ($0.id, $0) })

        let cardsPerPlayer: Int = allCards.count / players.count
        var remaining: [Card] = allCards
        var states: [PlayerState] = []

        for player in players {
            let hand: [Card] = Array(remaining.prefix(cardsPerPlayer))
            remaining.removeFirst(cardsPerPlayer)
            states.append(PlayerState(
                player: player,
                hand: hand.map(\.id)
            ))
        }

        self.playerStates = states

        let firstBidderIndex: Int = (dealerIndex + 1) % players.count
        self.state = .bidding(playerID: players[firstBidderIndex].id)
    }

    /// Starts the next hand with carried-over scores/bags.
    /// Returns `nil` when a player has already reached `ruleOptions.scoreLimit`.
    public static func nextRound(
        previous: Round,
        cookedDeck: [Card]? = nil
    ) throws -> Round? {
        let players: [Player] = previous.playerStates.map(\.player)

        if previous.ruleOptions.scoreLimit > 0,
           players.contains(where: { $0.score >= previous.ruleOptions.scoreLimit }) {
            return nil
        }

        let nextDealer: Int = (previous.dealerIndex + 1) % players.count
        return try .init(
            ruleOptions: previous.ruleOptions,
            players: players,
            cookedDeck: cookedDeck,
            dealerIndex: nextDealer
        )
    }
}
