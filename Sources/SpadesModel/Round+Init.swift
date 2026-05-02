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
}
