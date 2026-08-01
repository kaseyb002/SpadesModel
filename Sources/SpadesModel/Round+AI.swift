import Foundation

// MARK: - Difficulty

public enum AIDifficulty: String, Equatable, Codable, Sendable, CaseIterable {
    case easy
    case medium
    case hard
}

// MARK: - AIEngine

public struct AIEngine: Sendable {
    public let difficulty: AIDifficulty

    public init(difficulty: AIDifficulty = .medium) {
        self.difficulty = difficulty
    }

    // MARK: - Public API

    public func makeBid(for round: Round, playerID: PlayerID) -> Int {
        guard let ps: PlayerState = round.playerState(for: playerID) else { return 1 }
        let hand: [Card] = ps.hand.compactMap { round.cardsMap[$0] }

        let estimate: Int
        switch difficulty {
        case .easy:
            estimate = bidEasy(hand: hand, tricksPerHand: round.tricksPerHand)
        case .medium:
            estimate = bidMedium(hand: hand, tricksPerHand: round.tricksPerHand)
        case .hard:
            estimate = bidHard(hand: hand, tricksPerHand: round.tricksPerHand)
        }

        if round.ruleOptions.nilAllowed,
           shouldBidNil(hand: hand, estimate: estimate) {
            return 0
        }

        return max(1, estimate)
    }

    public func chooseCard(for round: Round, playerID: PlayerID) -> CardID? {
        let legal: [Card] = round.legalCards(for: playerID)
        guard !legal.isEmpty else { return nil }

        guard let ps: PlayerState = round.playerState(for: playerID) else {
            return legal.first?.id
        }

        // Prefer dumping winners when trying to make nil.
        if ps.bid == 0 {
            return playForNil(legal: legal, round: round)
        }

        switch difficulty {
        case .easy:
            return playEasy(legal: legal)
        case .medium:
            return playMedium(legal: legal, round: round, playerState: ps)
        case .hard:
            return playHard(legal: legal, round: round, playerState: ps)
        }
    }

    public func makeMove(on round: inout Round, playerID: PlayerID) throws {
        switch round.state {
        case .bidding(let id) where id == playerID:
            if difficulty == .hard,
               round.canPlaceBlindNil(playerID: playerID),
               shouldBidBlindNil(in: round, playerID: playerID) {
                try round.placeBlindNil(playerID: playerID)
            } else {
                let bid: Int = makeBid(for: round, playerID: playerID)
                try round.placeBid(playerID: playerID, bid: bid)
            }

        case .playing(let id) where id == playerID:
            guard let cardID: CardID = chooseCard(for: round, playerID: playerID) else {
                return
            }
            try round.playCard(playerID: playerID, cardID: cardID)

        default:
            break
        }
    }

    // MARK: - Bidding Strategies

    private func shouldBidNil(hand: [Card], estimate: Int) -> Bool {
        guard estimate <= 1 else { return false }
        let highSpades: Int = hand.filter { $0.suit == .spades && $0.rank >= .queen }.count
        let aces: Int = hand.filter { $0.rank == .ace }.count
        return highSpades == 0 && aces == 0 && difficulty != .easy
    }

    private func shouldBidBlindNil(in round: Round, playerID: PlayerID) -> Bool {
        guard let score: Int = round.score(for: playerID) else { return false }
        let leader: Int
        switch round.mode {
        case .cutthroat:
            leader = round.playerStates.map(\.player.score).max() ?? 0
        case .partnership:
            leader = round.partnerships.map(\.score).max() ?? 0
        }
        return leader - score >= 200
    }

    private func playForNil(legal: [Card], round: Round) -> CardID? {
        if round.currentTrick.isEmpty {
            return legal.min(by: { $0.rank < $1.rank })?.id
        }

        guard let leadSuit: Suit = round.leadSuit,
              let leadPlay: Round.TrickPlay = round.currentTrick.first,
              let leadCard: Card = round.cardsMap[leadPlay.cardID] else {
            return legal.min(by: { $0.rank < $1.rank })?.id
        }

        let currentWinner: Card = round.currentTrick.compactMap { play -> Card? in
            round.cardsMap[play.cardID]
        }.reduce(leadCard) { best, card in
            round.beats(card, beats: best, leadSuit: leadSuit) ? card : best
        }

        let losingCards: [Card] = legal.filter { !round.beats($0, beats: currentWinner, leadSuit: leadSuit) }
        if let safe: Card = losingCards.max(by: { $0.rank < $1.rank }) {
            return safe.id
        }
        return legal.min(by: { $0.rank < $1.rank })?.id
    }

    private func bidEasy(hand: [Card], tricksPerHand: Int) -> Int {
        let spadeCount: Int = hand.filter { $0.suit == .spades }.count
        let highCards: Int = hand.filter { $0.rank >= .queen }.count
        let estimate: Int = max(1, (spadeCount + highCards + 1) / 2)
        return min(estimate, tricksPerHand)
    }

    private func bidMedium(hand: [Card], tricksPerHand: Int) -> Int {
        var estimate: Int = 0

        let spades: [Card] = hand.filter { $0.suit == .spades }.sorted { $0.rank > $1.rank }
        for (i, spade) in spades.enumerated() {
            if spade.rank >= .jack || i < 2 {
                estimate += 1
            }
        }

        let nonSpades: [Suit: [Card]] = Dictionary(
            grouping: hand.filter { $0.suit != .spades },
            by: \.suit
        )
        for (_, cards) in nonSpades {
            let sorted: [Card] = cards.sorted { $0.rank > $1.rank }
            if let top: Card = sorted.first, top.rank >= .king {
                estimate += 1
            }
        }

        return max(1, min(estimate, tricksPerHand))
    }

    private func bidHard(hand: [Card], tricksPerHand: Int) -> Int {
        var estimate: Double = 0.0

        let spades: [Card] = hand.filter { $0.suit == .spades }.sorted { $0.rank > $1.rank }
        for spade in spades {
            switch spade.rank {
            case .ace: estimate += 1.0
            case .king: estimate += 0.9
            case .queen: estimate += 0.7
            case .jack: estimate += 0.5
            default: estimate += 0.2
            }
        }

        let nonSpades: [Suit: [Card]] = Dictionary(
            grouping: hand.filter { $0.suit != .spades },
            by: \.suit
        )
        for (_, cards) in nonSpades {
            let sorted: [Card] = cards.sorted { $0.rank > $1.rank }
            let suitLength: Int = sorted.count
            for (i, card) in sorted.enumerated() {
                switch card.rank {
                case .ace:
                    estimate += suitLength >= 3 ? 1.0 : 0.8
                case .king:
                    estimate += suitLength >= 3 ? 0.7 : 0.4
                case .queen:
                    if i == 0 && suitLength >= 4 {
                        estimate += 0.3
                    }
                default:
                    break
                }
            }

            if suitLength <= 1 && !spades.isEmpty {
                estimate += 0.3
            }
        }

        let result: Int = max(1, Int(estimate.rounded()))
        return min(result, tricksPerHand)
    }

    // MARK: - Play Strategies

    private func playEasy(legal: [Card]) -> CardID {
        legal.randomElement()!.id
    }

    private func playMedium(legal: [Card], round: Round, playerState: PlayerState) -> CardID {
        let isLeading: Bool = round.currentTrick.isEmpty

        if isLeading {
            return leadMedium(legal: legal, round: round, playerState: playerState)
        }
        return followMedium(legal: legal, round: round, playerState: playerState)
    }

    private func playHard(legal: [Card], round: Round, playerState: PlayerState) -> CardID {
        let isLeading: Bool = round.currentTrick.isEmpty

        if isLeading {
            return leadHard(legal: legal, round: round, playerState: playerState)
        }
        return followHard(legal: legal, round: round, playerState: playerState)
    }

    // MARK: - Medium Lead

    private func leadMedium(legal: [Card], round: Round, playerState: PlayerState) -> CardID {
        let bid: Int = playerState.bid ?? 1
        let tricksNeeded: Int = bid - playerState.tricksWon

        if tricksNeeded > 0 {
            let nonSpades: [Card] = legal.filter { $0.suit != .spades }
            if let highCard: Card = nonSpades.filter({ $0.rank >= .king }).first {
                return highCard.id
            }
            if let topSpade: Card = legal.filter({ $0.suit == .spades }).max(by: { $0.rank < $1.rank }) {
                return topSpade.id
            }
        }

        let lowest: Card = legal.min(by: { $0.rank < $1.rank })!
        return lowest.id
    }

    // MARK: - Medium Follow

    private func followMedium(legal: [Card], round: Round, playerState: PlayerState) -> CardID {
        guard let currentWinner: (playerID: PlayerID, card: Card) = currentTrickWinner(round: round) else {
            return legal.first!.id
        }

        let bid: Int = playerState.bid ?? 1
        let tricksNeeded: Int = bid - playerState.tricksWon
        let leadSuit: Suit? = round.leadSuit

        if tricksNeeded > 0 {
            let winners: [Card] = legal.filter { card in
                if let ls: Suit = leadSuit {
                    return round.beats(card, beats: currentWinner.card, leadSuit: ls)
                }
                return false
            }
            if let cheapestWinner: Card = winners.min(by: { $0.rank < $1.rank }) {
                return cheapestWinner.id
            }
        }

        return legal.min(by: { $0.rank < $1.rank })!.id
    }

    // MARK: - Hard Lead

    private func leadHard(legal: [Card], round: Round, playerState: PlayerState) -> CardID {
        let bid: Int = playerState.bid ?? 1
        let tricksNeeded: Int = bid - playerState.tricksWon

        if tricksNeeded > 0 {
            let nonSpades: [Card] = legal.filter { $0.suit != .spades }

            if let ace: Card = nonSpades.first(where: { $0.rank == .ace }) {
                return ace.id
            }

            let suitGroups: [Suit: [Card]] = Dictionary(grouping: nonSpades, by: \.suit)
            if let shortSuit: (key: Suit, value: [Card]) = suitGroups
                .filter({ $0.value.count <= 2 })
                .min(by: { $0.value.count < $1.value.count }) {
                return shortSuit.value.min(by: { $0.rank < $1.rank })!.id
            }

            if let king: Card = nonSpades.first(where: { $0.rank == .king }) {
                return king.id
            }
        }

        if tricksNeeded <= 0 {
            return legal.min(by: { $0.rank < $1.rank })!.id
        }

        return legal.max(by: { $0.rank < $1.rank })!.id
    }

    // MARK: - Hard Follow

    private func followHard(legal: [Card], round: Round, playerState: PlayerState) -> CardID {
        guard let currentWinner: (playerID: PlayerID, card: Card) = currentTrickWinner(round: round) else {
            return legal.first!.id
        }

        let bid: Int = playerState.bid ?? 1
        let tricksNeeded: Int = bid - playerState.tricksWon
        let leadSuit: Suit? = round.leadSuit
        let isLastToPlay: Bool = round.currentTrick.count == round.playerStates.count - 1

        if tricksNeeded > 0 {
            let winners: [Card] = legal.filter { card in
                if let ls: Suit = leadSuit {
                    return round.beats(card, beats: currentWinner.card, leadSuit: ls)
                }
                return false
            }

            if !winners.isEmpty {
                if isLastToPlay {
                    return winners.min(by: { $0.rank < $1.rank })!.id
                }
                return winners.max(by: { $0.rank < $1.rank })!.id
            }
        }

        if tricksNeeded <= 0 {
            let losers: [Card] = legal.filter { card in
                if let ls: Suit = leadSuit {
                    return !round.beats(card, beats: currentWinner.card, leadSuit: ls)
                }
                return true
            }
            if let lowest: Card = losers.min(by: { $0.rank < $1.rank }) {
                return lowest.id
            }
        }

        return legal.min(by: { $0.rank < $1.rank })!.id
    }

    // MARK: - Helpers

    private func currentTrickWinner(round: Round) -> (playerID: PlayerID, card: Card)? {
        guard let leadPlay: Round.TrickPlay = round.currentTrick.first,
              let leadCard: Card = round.cardsMap[leadPlay.cardID] else { return nil }

        let leadSuit: Suit = leadCard.suit
        var winnerID: PlayerID = leadPlay.playerID
        var winnerCard: Card = leadCard

        for play in round.currentTrick.dropFirst() {
            guard let card: Card = round.cardsMap[play.cardID] else { continue }
            if round.beats(card, beats: winnerCard, leadSuit: leadSuit) {
                winnerID = play.playerID
                winnerCard = card
            }
        }

        return (playerID: winnerID, card: winnerCard)
    }
}

// MARK: - Round Extension for AI

extension Round {
    public mutating func makeAIMove(difficulty: AIDifficulty = .medium) throws {
        guard let playerID: PlayerID = currentPlayerID else {
            return
        }
        try AIEngine(difficulty: difficulty).makeMove(on: &self, playerID: playerID)
    }
}
