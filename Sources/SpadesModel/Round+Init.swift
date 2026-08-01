import Foundation

extension Round {
    public init(
        id: String = UUID().uuidString,
        started: Date = .now,
        ruleOptions: RuleOptions = .classic,
        players: [Player],
        partnerships: [Partnership]? = nil,
        cookedDeck: [Card]? = nil,
        dealerIndex: Int = 0
    ) throws {
        let mode: GameMode = try .init(playerCount: players.count)
        guard Set(players.map(\.id)).count == players.count else {
            throw SpadesModelError.duplicatePlayers
        }
        guard players.indices.contains(dealerIndex) else {
            throw SpadesModelError.invalidDealer
        }

        self.id = id
        self.started = started
        self.ruleOptions = ruleOptions
        self.mode = mode
        self.dealerIndex = dealerIndex
        self.spadesBroken = false
        self.currentTrick = []
        self.completedTricks = []
        self.log = .init()
        self.ended = nil
        self.partnerships = try Self.makePartnerships(
            mode: mode,
            players: players,
            carried: partnerships
        )

        let allCards: [Card]
        if let cookedDeck {
            allCards = cookedDeck
        } else {
            allCards = [Card].deck(for: players.count).shuffled()
        }

        let expectedCardCount: Int = mode == .cutthroat ? 51 : 52
        guard allCards.count == expectedCardCount,
              Set(allCards.map(\.id)).count == expectedCardCount else {
            throw SpadesModelError.invalidDeck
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
        self.state = .bidding(playerId: players[firstBidderIndex].id)
    }

    /// Starts the next hand with carried-over scores/bags.
    /// Returns `nil` when a player has already reached `ruleOptions.scoreLimit`.
    public static func nextRound(
        previous: Round,
        cookedDeck: [Card]? = nil
    ) throws -> Round? {
        let players: [Player] = previous.playerStates.map(\.player)

        if previous.gameWinnerMeetingScoreLimit() != nil {
            return nil
        }

        let nextDealer: Int = (previous.dealerIndex + 1) % players.count
        return try .init(
            ruleOptions: previous.ruleOptions,
            players: players,
            partnerships: previous.partnerships,
            cookedDeck: cookedDeck,
            dealerIndex: nextDealer
        )
    }

    private static func makePartnerships(
        mode: GameMode,
        players: [Player],
        carried: [Partnership]?
    ) throws -> [Partnership] {
        guard mode == .partnership else { return [] }

        let expectedPlayerIDs: [[PlayerID]] = [
            [players[0].id, players[2].id],
            [players[1].id, players[3].id],
        ]

        if let carried {
            let isValid: Bool = carried.count == 2 && zip(carried, expectedPlayerIDs).allSatisfy {
                $0.playerIDs == $1
            }
            guard isValid else { throw SpadesModelError.invalidPartnerships }
            return carried
        }

        return expectedPlayerIDs.enumerated().map { index, playerIDs in
            Partnership(id: "partnership-\(index + 1)", playerIDs: playerIDs)
        }
    }
}
