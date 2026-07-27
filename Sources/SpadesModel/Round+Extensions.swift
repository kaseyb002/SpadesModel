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

    public var winner: Player? {
        if case .gameComplete(let winnerID) = state {
            return player(byID: winnerID)
        }
        return playerMeetingScoreLimit()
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
            guard let myScore: Int = player(byID: playerID)?.score else { return false }
            let leaderScore: Int = playerStates.map(\.player.score).max() ?? 0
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

    public func rankings() -> [(player: Player, score: Int)] {
        playerStates
            .map { (player: $0.player, score: $0.player.score) }
            .sorted { $0.score > $1.score }
    }

    public var leadSuit: Suit? {
        guard let leadPlay: TrickPlay = currentTrick.first,
              let leadCard: Card = cardsMap[leadPlay.cardID] else { return nil }
        return leadCard.suit
    }

    func playerMeetingScoreLimit() -> Player? {
        let limit: Int = ruleOptions.scoreLimit
        guard limit > 0 else { return nil }

        let qualified: [Player] = playerStates
            .map(\.player)
            .filter { $0.score >= limit }
            .sorted { lhs, rhs in
                if lhs.score != rhs.score { return lhs.score > rhs.score }
                return lhs.bags < rhs.bags
            }

        return qualified.first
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
