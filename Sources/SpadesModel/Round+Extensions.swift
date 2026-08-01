import Foundation

extension Round {
    public var isComplete: Bool {
        switch state {
        case .handComplete, .gameComplete:
            true
        case .bidding, .playing:
            false
        }
    }

    public var isGameComplete: Bool {
        if case .gameComplete = state { return true }
        return false
    }

    public var currentPlayerID: PlayerID? {
        switch state {
        case .bidding(let id): id
        case .playing(let id): id
        case .handComplete, .gameComplete: nil
        }
    }

    public var currentPlayer: Player? {
        guard let id: PlayerID = currentPlayerID else { return nil }
        return player(byID: id)
    }

    public var winner: GameWinner? {
        if case .gameComplete(let winner) = state { return winner }
        return gameWinnerMeetingScoreLimit()
    }

    public func player(byID id: PlayerID) -> Player? {
        playerStates.first(where: { $0.player.id == id })?.player
    }

    public func playerState(for playerID: PlayerID) -> PlayerState? {
        playerStates.first(where: { $0.player.id == playerID })
    }

    public func playerStateIndex(for playerID: PlayerID) -> Int? {
        playerStates.firstIndex(where: { $0.player.id == playerID })
    }

    public func partnership(for playerID: PlayerID) -> Partnership? {
        partnerships.first { $0.contains(playerID: playerID) }
    }

    public func partnership(byID id: PartnershipID) -> Partnership? {
        partnerships.first { $0.id == id }
    }

    public func score(for playerID: PlayerID) -> Int? {
        switch mode {
        case .cutthroat: player(byID: playerID)?.score
        case .partnership: partnership(for: playerID)?.score
        }
    }

    public func bags(for playerID: PlayerID) -> Int? {
        switch mode {
        case .cutthroat: player(byID: playerID)?.bags
        case .partnership: partnership(for: playerID)?.bags
        }
    }

    public var tricksPerHand: Int {
        guard let firstHand: Int = playerStates.first?.hand.count,
              firstHand > 0 else {
            let totalCards: Int = cardsMap.count
            return totalCards / max(playerStates.count, 1)
        }
        return playerStates.first!.hand.count + completedTricks.count
    }

    public var allBidsPlaced: Bool {
        playerStates.allSatisfy { $0.bid != nil }
    }

    /// Whether the current bidder may place a blind nil under the active rules.
    public func canPlaceBlindNil(playerID: PlayerID) -> Bool {
        switch ruleOptions.blindNil {
        case .never:
            return false
        case .anytime:
            return true
        case .whenBehindBy(let points):
            guard let myScore: Int = score(for: playerID) else { return false }
            let leaderScore: Int
            switch mode {
            case .cutthroat: leaderScore = playerStates.map(\.player.score).max() ?? 0
            case .partnership: leaderScore = partnerships.map(\.score).max() ?? 0
            }
            return leaderScore - myScore >= points
        }
    }

    /// Legal non-blind bids for a player (`0` included when nil is allowed).
    public func legalBids(for playerID: PlayerID) -> [Int] {
        var bids: [Int] = Array(1...tricksPerHand)
        if ruleOptions.nilAllowed {
            bids.insert(0, at: 0)
        }
        _ = playerID
        return bids
    }

    public func legalCards(for playerID: PlayerID) -> [Card] {
        guard let psIndex: Int = playerStateIndex(for: playerID) else { return [] }
        let hand: [CardID] = playerStates[psIndex].hand
        guard !hand.isEmpty else { return [] }

        let isLeading: Bool = currentTrick.isEmpty

        if isLeading {
            if !spadesBroken {
                let nonSpades: [Card] = hand.compactMap { id in
                    guard let card: Card = cardsMap[id], card.suit != .spades else { return nil }
                    return card
                }
                if !nonSpades.isEmpty {
                    return nonSpades
                }
            }
            return hand.compactMap { cardsMap[$0] }
        }

        guard let leadPlay: TrickPlay = currentTrick.first,
              let leadCard: Card = cardsMap[leadPlay.cardID] else {
            return hand.compactMap { cardsMap[$0] }
        }

        let leadSuit: Suit = leadCard.suit
        let suitCards: [Card] = hand.compactMap { id in
            guard let card: Card = cardsMap[id], card.suit == leadSuit else { return nil }
            return card
        }

        if !suitCards.isEmpty {
            return suitCards
        }

        return hand.compactMap { cardsMap[$0] }
    }

    public func rankings() -> [Standing] {
        let standings: [Standing]
        switch mode {
        case .cutthroat:
            standings = playerStates.map {
                Standing(
                    competitor: .player($0.player.id),
                    score: $0.player.score,
                    bags: $0.player.bags
                )
            }
        case .partnership:
            standings = partnerships.map {
                Standing(
                    competitor: .partnership($0.id),
                    score: $0.score,
                    bags: $0.bags
                )
            }
        }
        return standings.sorted {
            if $0.score != $1.score { return $0.score > $1.score }
            return $0.bags < $1.bags
        }
    }

    public var leadSuit: Suit? {
        guard let leadPlay: TrickPlay = currentTrick.first,
              let leadCard: Card = cardsMap[leadPlay.cardID] else { return nil }
        return leadCard.suit
    }

    func gameWinnerMeetingScoreLimit() -> GameWinner? {
        let limit: Int = ruleOptions.scoreLimit
        guard limit > 0 else { return nil }

        switch mode {
        case .cutthroat:
            return playerStates.map(\.player)
                .filter { $0.score >= limit }
                .sorted {
                    if $0.score != $1.score { return $0.score > $1.score }
                    return $0.bags < $1.bags
                }
                .first.map { .player($0.id) }
        case .partnership:
            return rankings()
                .first(where: { $0.score >= limit })
                .flatMap {
                    guard case .partnership(let id) = $0.competitor else { return nil }
                    return .partnership(id)
                }
        }
    }
}

extension Round.State {
    public var isComplete: Bool {
        switch self {
        case .handComplete, .gameComplete: true
        case .bidding, .playing: false
        }
    }
}
