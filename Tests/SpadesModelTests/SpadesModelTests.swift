import Foundation
import Testing
@testable import SpadesModel

// MARK: - Test Helpers

private func makePlayers(count: Int = 4) -> [Player] {
    let names: [String] = ["Alice", "Bob", "Charlie", "Diana", "Eve", "Frank"]
    return (0..<count).map { i in
        Player(id: "p\(i + 1)", name: names[i])
    }
}

private func makeCookedDeck(playerCount: Int) -> [Card] {
    [Card].deck(for: playerCount)
}

private func makeReadyRound(playerCount: Int = 4) throws -> Round {
    let players: [Player] = makePlayers(count: playerCount)
    let deck: [Card] = makeCookedDeck(playerCount: playerCount)
    return try Round(
        players: players,
        cookedDeck: deck
    )
}

private func makeRoundAfterBidding(playerCount: Int = 4, bid: Int = 3) throws -> Round {
    var round: Round = try makeReadyRound(playerCount: playerCount)
    let tricksPerHand: Int = round.tricksPerHand

    for _ in 0..<playerCount {
        guard case .bidding(let biddingPlayerID) = round.state else { break }
        let playerBid: Int = min(bid, tricksPerHand)
        try round.placeBid(playerID: biddingPlayerID, bid: playerBid)
    }
    return round
}

// MARK: - Initialization Tests

@Test
func initializeRound() throws {
    let round: Round = try makeReadyRound()

    #expect(round.playerStates.count == 4)
    #expect(round.playerStates[0].hand.count == 13)
    #expect(round.playerStates[1].hand.count == 13)
    #expect(round.playerStates[2].hand.count == 13)
    #expect(round.playerStates[3].hand.count == 13)
    #expect(round.cardsMap.count == 52)
    #expect(round.spadesBroken == false)
    #expect(round.completedTricks.isEmpty)
    #expect(round.currentTrick.isEmpty)

    if case .bidding(let id) = round.state {
        #expect(id == "p2")
    } else {
        Issue.record("Expected bidding state")
    }
}

@Test
func initializeRoundFailsWithTooFewPlayers() {
    #expect(throws: SpadesModelError.notEnoughPlayers) {
        try Round(players: [Player(id: "solo", name: "Solo")])
    }
}

@Test
func initializeRoundFailsWithTooManyPlayers() {
    let players: [Player] = (1...7).map {
        Player(id: "p\($0)", name: "Player \($0)")
    }
    #expect(throws: SpadesModelError.tooManyPlayers) {
        try Round(players: players)
    }
}

@Test
func initializeTwoPlayerRound() throws {
    let round: Round = try makeReadyRound(playerCount: 2)

    #expect(round.playerStates.count == 2)
    #expect(round.playerStates[0].hand.count == 26)
    #expect(round.playerStates[1].hand.count == 26)
    #expect(round.cardsMap.count == 52)
}

@Test
func initializeThreePlayerRound() throws {
    let round: Round = try makeReadyRound(playerCount: 3)

    #expect(round.playerStates.count == 3)
    #expect(round.playerStates[0].hand.count == 17)
    #expect(round.playerStates[1].hand.count == 17)
    #expect(round.playerStates[2].hand.count == 17)
    #expect(round.cardsMap.count == 51)
}

@Test
func initializeFivePlayerRound() throws {
    let round: Round = try makeReadyRound(playerCount: 5)

    #expect(round.playerStates.count == 5)
    for ps in round.playerStates {
        #expect(ps.hand.count == 10)
    }
    #expect(round.cardsMap.count == 50)
}

@Test
func initializeSixPlayerRound() throws {
    let round: Round = try makeReadyRound(playerCount: 6)

    #expect(round.playerStates.count == 6)
    for ps in round.playerStates {
        #expect(ps.hand.count == 8)
    }
    #expect(round.cardsMap.count == 48)
}

// MARK: - Deck Tests

@Test
func standardDeck() {
    let deck: [Card] = [Card].standardDeck()
    #expect(deck.count == 52)

    let suits: Set<Suit> = Set(deck.map(\.suit))
    #expect(suits.count == 4)

    let ranks: Set<Rank> = Set(deck.map(\.rank))
    #expect(ranks.count == 13)
}

@Test
func deckForThreePlayers() {
    let deck: [Card] = [Card].deck(for: 3)
    #expect(deck.count == 51)
    #expect(deck.allSatisfy { $0.suit != .clubs || $0.rank != .two })
}

@Test
func deckForFivePlayers() {
    let deck: [Card] = [Card].deck(for: 5)
    #expect(deck.count == 50)
}

@Test
func deckForSixPlayers() {
    let deck: [Card] = [Card].deck(for: 6)
    #expect(deck.count == 48)
}

@Test
func deckNeverRemovesSpades() {
    for playerCount in 2...6 {
        let deck: [Card] = [Card].deck(for: playerCount)
        let spadeCount: Int = deck.filter { $0.suit == .spades }.count
        #expect(spadeCount == 13, "Spades should never be removed for \(playerCount) players")
    }
}

// MARK: - Bidding Tests

@Test
func placeBid() throws {
    var round: Round = try makeReadyRound()

    try round.placeBid(playerID: "p2", bid: 3)

    #expect(round.playerStates[1].bid == 3)
    #expect(round.log.actions.count == 1)

    if case .bidding(let nextID) = round.state {
        #expect(nextID == "p3")
    } else {
        Issue.record("Expected bidding state for p3")
    }
}

@Test
func allBidsTransitionsToPlaying() throws {
    var round: Round = try makeReadyRound()

    try round.placeBid(playerID: "p2", bid: 3)
    try round.placeBid(playerID: "p3", bid: 4)
    try round.placeBid(playerID: "p4", bid: 3)
    try round.placeBid(playerID: "p1", bid: 3)

    if case .playing(let id) = round.state {
        #expect(id == "p2")
    } else {
        Issue.record("Expected playing state after all bids")
    }

    #expect(round.allBidsPlaced)
}

@Test
func invalidBidTooLow() throws {
    var round: Round = try Round(
        ruleOptions: .init(nilAllowed: false),
        players: makePlayers()
    )

    #expect(throws: SpadesModelError.nilNotAllowed) {
        try round.placeBid(playerID: "p2", bid: 0)
    }
}

@Test
func invalidBidNegative() throws {
    var round: Round = try makeReadyRound()

    #expect(throws: SpadesModelError.invalidBid) {
        try round.placeBid(playerID: "p2", bid: -1)
    }
}

@Test
func nilBidAllowed() throws {
    var round: Round = try makeReadyRound()

    try round.placeBid(playerID: "p2", bid: 0)

    #expect(round.playerStates[1].bid == 0)
    #expect(round.playerStates[1].isBlindNil == false)
}

@Test
func nilBidRejectedWhenDisabled() throws {
    var round: Round = try Round(
        ruleOptions: .init(nilAllowed: false),
        players: makePlayers()
    )

    #expect(throws: SpadesModelError.nilNotAllowed) {
        try round.placeBid(playerID: "p2", bid: 0)
    }
}

@Test
func invalidBidTooHigh() throws {
    var round: Round = try makeReadyRound()

    #expect(throws: SpadesModelError.invalidBid) {
        try round.placeBid(playerID: "p2", bid: 14)
    }
}

@Test
func bidWrongPlayer() throws {
    var round: Round = try makeReadyRound()

    #expect(throws: SpadesModelError.notYourTurn) {
        try round.placeBid(playerID: "p1", bid: 3)
    }
}

@Test
func bidWhenNotBiddingPhase() throws {
    var round: Round = try makeRoundAfterBidding()

    #expect(throws: SpadesModelError.notInBiddingPhase) {
        try round.placeBid(playerID: "p2", bid: 3)
    }
}

// MARK: - Card Playing Tests

@Test
func playCard() throws {
    var round: Round = try makeRoundAfterBidding()

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let legal: [Card] = round.legalCards(for: leaderID)
    #expect(!legal.isEmpty)

    let cardToPlay: Card = legal.first!
    try round.playCard(playerID: leaderID, cardID: cardToPlay.id)

    #expect(round.currentTrick.count == 1)
    #expect(round.currentTrick[0].playerID == leaderID)
    #expect(round.currentTrick[0].cardID == cardToPlay.id)
}

@Test
func mustFollowSuit() throws {
    var round: Round = try makeRoundAfterBidding()

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let leaderCards: [Card] = round.playerStates[round.playerStateIndex(for: leaderID)!]
        .hand.compactMap { round.cardsMap[$0] }
    let nonSpade: Card? = leaderCards.first(where: { $0.suit != .spades })

    if let card: Card = nonSpade {
        try round.playCard(playerID: leaderID, cardID: card.id)

        guard case .playing(let followerID) = round.state else {
            Issue.record("Expected playing state for follower")
            return
        }

        let followerIndex: Int = round.playerStateIndex(for: followerID)!
        let followerCards: [Card] = round.playerStates[followerIndex]
            .hand.compactMap { round.cardsMap[$0] }

        let hasSameSuit: Bool = followerCards.contains { $0.suit == card.suit }
        if hasSameSuit {
            let wrongSuitCard: Card? = followerCards.first { $0.suit != card.suit }
            if let wrong: Card = wrongSuitCard {
                #expect(throws: SpadesModelError.mustFollowSuit) {
                    try round.playCard(playerID: followerID, cardID: wrong.id)
                }
            }
        }
    }
}

@Test
func spadesCannotLeadUnlessBroken() throws {
    var round: Round = try makeRoundAfterBidding()

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let leaderIndex: Int = round.playerStateIndex(for: leaderID)!
    let leaderCards: [Card] = round.playerStates[leaderIndex]
        .hand.compactMap { round.cardsMap[$0] }

    let hasNonSpade: Bool = leaderCards.contains { $0.suit != .spades }
    let spade: Card? = leaderCards.first { $0.suit == .spades }

    if hasNonSpade, let spade {
        #expect(throws: SpadesModelError.spadesNotBroken) {
            try round.playCard(playerID: leaderID, cardID: spade.id)
        }
    }
}

@Test
func spadesCanLeadWhenBroken() throws {
    var round: Round = try makeRoundAfterBidding()
    round.spadesBroken = true

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let leaderIndex: Int = round.playerStateIndex(for: leaderID)!
    let spade: Card? = round.playerStates[leaderIndex]
        .hand.compactMap({ round.cardsMap[$0] })
        .first(where: { $0.suit == .spades })

    if let spade {
        try round.playCard(playerID: leaderID, cardID: spade.id)
        #expect(round.currentTrick.count == 1)
    }
}

@Test
func playCardNotInHand() throws {
    var round: Round = try makeRoundAfterBidding()

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    #expect(throws: SpadesModelError.cardNotInHand) {
        try round.playCard(playerID: leaderID, cardID: 9999)
    }
}

@Test
func playCardWrongPlayer() throws {
    var round: Round = try makeRoundAfterBidding()

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let otherID: PlayerID = round.playerStates.first(where: { $0.player.id != leaderID })!.player.id

    let otherCards: [Card] = round.playerState(for: otherID)!
        .hand.compactMap { round.cardsMap[$0] }

    if let card: Card = otherCards.first {
        #expect(throws: SpadesModelError.notYourTurn) {
            try round.playCard(playerID: otherID, cardID: card.id)
        }
    }
}

// MARK: - Trick Resolution Tests

@Test
func trickResolution() throws {
    var round: Round = try makeRoundAfterBidding()

    for _ in 0..<4 {
        guard case .playing(let playerID) = round.state else {
            Issue.record("Expected playing state")
            return
        }
        let legal: [Card] = round.legalCards(for: playerID)
        try round.playCard(playerID: playerID, cardID: legal.first!.id)
    }

    #expect(round.completedTricks.count == 1)
    #expect(round.currentTrick.isEmpty)

    let totalTricksWon: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
    #expect(totalTricksWon == 1)
}

@Test
func trumpBeatsLeadSuit() throws {
    let players: [Player] = makePlayers(count: 2)
    let aceOfHearts: Card = Card(id: 0, suit: .hearts, rank: .ace)
    let twoOfSpades: Card = Card(id: 1, suit: .spades, rank: .two)
    let fillerCards: [Card] = (2..<52).map { id in
        Card(id: id, suit: .diamonds, rank: Rank.allCases[id % 13])
    }
    let deck: [Card] = [aceOfHearts, twoOfSpades] + fillerCards

    var round: Round = try Round(players: players, cookedDeck: deck)

    try round.placeBid(playerID: "p2", bid: 5)
    try round.placeBid(playerID: "p1", bid: 5)

    guard case .playing(let firstID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let firstIndex: Int = round.playerStateIndex(for: firstID)!
    let firstHand: [CardID] = round.playerStates[firstIndex].hand
    let heartInHand: Card? = firstHand.compactMap({ round.cardsMap[$0] })
        .first(where: { $0.suit == .hearts })

    if let heart: Card = heartInHand {
        try round.playCard(playerID: firstID, cardID: heart.id)

        guard case .playing(let secondID) = round.state else { return }
        let secondIndex: Int = round.playerStateIndex(for: secondID)!
        let secondHand: [CardID] = round.playerStates[secondIndex].hand

        let hasHearts: Bool = secondHand.contains { round.cardsMap[$0]?.suit == .hearts }
        if !hasHearts {
            let spadeInHand: Card? = secondHand.compactMap({ round.cardsMap[$0] })
                .first(where: { $0.suit == .spades })
            if let spade: Card = spadeInHand {
                try round.playCard(playerID: secondID, cardID: spade.id)

                #expect(round.completedTricks.count == 1)
                #expect(round.completedTricks[0].winnerID == secondID)
                #expect(round.spadesBroken == true)
            }
        }
    }
}

// MARK: - Scoring Tests

@Test
func scoringMadeBid() throws {
    var round: Round = try makeRoundAfterBidding(bid: 3)
    let engine: AIEngine = AIEngine(difficulty: .easy)

    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(round.isComplete)

    let totalTricks: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
    #expect(totalTricks == 13)
}

@Test
func bagPenalty() {
    var player: Player = Player(id: "test", name: "Test", score: 100, bags: 9)
    player.bags += 2
    let totalBags: Int = player.bags

    #expect(totalBags == 11)
}

@Test
func rankings() throws {
    var round: Round = try makeReadyRound()
    round.playerStates[0].player.score = 150
    round.playerStates[1].player.score = 200
    round.playerStates[2].player.score = 100
    round.playerStates[3].player.score = 175

    let ranks = round.rankings()
    #expect(ranks[0].player.id == "p2")
    #expect(ranks[1].player.id == "p4")
    #expect(ranks[2].player.id == "p1")
    #expect(ranks[3].player.id == "p3")
}

// MARK: - Legal Cards Tests

@Test
func legalCardsWhenLeading() throws {
    let round: Round = try makeRoundAfterBidding()

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let legal: [Card] = round.legalCards(for: leaderID)
    #expect(!legal.isEmpty)

    if !round.spadesBroken {
        let hasNonSpade: Bool = round.playerState(for: leaderID)!
            .hand.compactMap({ round.cardsMap[$0] })
            .contains(where: { $0.suit != .spades })
        if hasNonSpade {
            #expect(legal.allSatisfy { $0.suit != .spades })
        }
    }
}

@Test
func legalCardsAllSpadesCanLead() throws {
    var round: Round = try makeRoundAfterBidding()

    guard case .playing(let leaderID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let leaderIndex: Int = round.playerStateIndex(for: leaderID)!
    let allSpades: [CardID] = round.cardsMap.values
        .filter { $0.suit == .spades }
        .prefix(13)
        .map(\.id)
    round.playerStates[leaderIndex].hand = Array(allSpades)

    let legal: [Card] = round.legalCards(for: leaderID)
    #expect(!legal.isEmpty)
    #expect(legal.allSatisfy { $0.suit == .spades })
}

// MARK: - Fake Tests

@Test
func fakeFactories() throws {
    let player: Player = .fake()
    #expect(!player.id.isEmpty)

    let ps: PlayerState = .fake()
    #expect(ps.tricksWon == 0)

    let card: Card = .fake()
    #expect(card.suit == .spades)
    #expect(card.rank == .ace)

    let round: Round = try .fake()
    #expect(round.playerStates.count == 4)
}

@Test
func fakeCompletedRound() throws {
    let round: Round = try .fakeCompleted()

    #expect(round.isComplete)
    #expect(round.ended != nil)
    #expect(round.playerStates.count == 4)
    #expect(round.log.actions.count > 0)
}

// MARK: - Codable Tests

@Test
func roundCodable() throws {
    let round: Round = try makeReadyRound()

    let data: Data = try JSONEncoder().encode(round)
    let decoded: Round = try JSONDecoder().decode(Round.self, from: data)

    #expect(decoded.id == round.id)
    #expect(decoded.playerStates.count == round.playerStates.count)
    #expect(decoded.cardsMap.count == round.cardsMap.count)
}

@Test
func completedRoundCodable() throws {
    let round: Round = try .fakeCompleted()

    let data: Data = try JSONEncoder().encode(round)
    let decoded: Round = try JSONDecoder().decode(Round.self, from: data)

    #expect(decoded.isComplete)
    #expect(decoded.playerStates.count == round.playerStates.count)
}

// MARK: - AI Engine Tests

@Test
func aiEngineReturnsBid() throws {
    let round: Round = try makeReadyRound()
    let engine: AIEngine = AIEngine()

    guard case .bidding(let playerID) = round.state else {
        Issue.record("Expected bidding state")
        return
    }

    let bid: Int = engine.makeBid(for: round, playerID: playerID)
    #expect(bid >= 1)
    #expect(bid <= round.tricksPerHand)
}

@Test
func aiEngineReturnsLegalCard() throws {
    let round: Round = try makeRoundAfterBidding()
    let engine: AIEngine = AIEngine()

    guard case .playing(let playerID) = round.state else {
        Issue.record("Expected playing state")
        return
    }

    let cardID: CardID? = engine.chooseCard(for: round, playerID: playerID)
    #expect(cardID != nil)

    let legalIDs: Set<CardID> = Set(round.legalCards(for: playerID).map(\.id))
    #expect(legalIDs.contains(cardID!))
}

@Test
func aiEngineMakeMove() throws {
    var round: Round = try makeReadyRound()
    let engine: AIEngine = AIEngine()

    guard case .bidding(let playerID) = round.state else {
        Issue.record("Expected bidding state")
        return
    }

    try engine.makeMove(on: &round, playerID: playerID)
    #expect(round.playerState(for: playerID)?.bid != nil)
}

@Test
func aiEngineAllDifficulties() throws {
    for difficulty in AIDifficulty.allCases {
        var round: Round = try makeReadyRound()
        let engine: AIEngine = AIEngine(difficulty: difficulty)

        while !round.isComplete {
            guard let playerID: PlayerID = round.currentPlayerID else { break }
            try engine.makeMove(on: &round, playerID: playerID)
        }

        #expect(round.isComplete, "Game should complete with \(difficulty) difficulty")
        let totalTricks: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
        #expect(totalTricks == 13, "Total tricks should be 13 with \(difficulty) difficulty")
    }
}

// MARK: - Multi-Player AI Tests

@Test
func aiTwoPlayerGame() throws {
    var round: Round = try makeReadyRound(playerCount: 2)
    let engine: AIEngine = AIEngine(difficulty: .medium)

    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(round.isComplete)
    let totalTricks: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
    #expect(totalTricks == 26)
}

@Test
func aiThreePlayerGame() throws {
    var round: Round = try makeReadyRound(playerCount: 3)
    let engine: AIEngine = AIEngine(difficulty: .medium)

    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(round.isComplete)
    let totalTricks: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
    #expect(totalTricks == 17)
}

@Test
func aiFivePlayerGame() throws {
    var round: Round = try makeReadyRound(playerCount: 5)
    let engine: AIEngine = AIEngine(difficulty: .medium)

    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(round.isComplete)
    let totalTricks: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
    #expect(totalTricks == 10)
}

@Test
func aiSixPlayerGame() throws {
    var round: Round = try makeReadyRound(playerCount: 6)
    let engine: AIEngine = AIEngine(difficulty: .hard)

    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(round.isComplete)
    let totalTricks: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
    #expect(totalTricks == 8)
}

// MARK: - Full Round Playthrough

@Test
func fullRoundPlaythrough() throws {
    var round: Round = try Round(
        players: makePlayers(),
        cookedDeck: makeCookedDeck(playerCount: 4)
    )

    #expect(round.tricksPerHand == 13)

    if case .bidding(let firstBidder) = round.state {
        #expect(firstBidder == "p2")
    } else {
        Issue.record("Expected bidding state")
    }

    try round.placeBid(playerID: "p2", bid: 3)
    try round.placeBid(playerID: "p3", bid: 4)
    try round.placeBid(playerID: "p4", bid: 3)
    try round.placeBid(playerID: "p1", bid: 3)

    #expect(round.allBidsPlaced)

    if case .playing(let firstPlayer) = round.state {
        #expect(firstPlayer == "p2")
    } else {
        Issue.record("Expected playing state after bidding")
    }

    let engine: AIEngine = AIEngine(difficulty: .medium)
    var turnCount: Int = 0
    let maxTurns: Int = 200

    while !round.isComplete && turnCount < maxTurns {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
        turnCount += 1
    }

    #expect(round.isComplete, "Round should complete")
    #expect(round.ended != nil)

    let totalTricks: Int = round.playerStates.reduce(0) { $0 + $1.tricksWon }
    #expect(totalTricks == 13)

    #expect(round.completedTricks.count == 13)
    #expect(round.log.actions.count > 0)

    for ps in round.playerStates {
        #expect(ps.hand.isEmpty, "\(ps.player.name) should have no cards left")
    }
}

// MARK: - Multi-Hand Simulation

@Test
func multiHandSimulation() throws {
    var players: [Player] = makePlayers()
    let engine: AIEngine = AIEngine(difficulty: .hard)
    let targetScore: Int = 200

    for hand in 0..<20 {
        let deck: [Card] = [Card].deck(for: 4).shuffled()
        var round: Round = try Round(
            players: players,
            cookedDeck: deck,
            dealerIndex: hand % 4
        )

        while !round.isComplete {
            guard let playerID: PlayerID = round.currentPlayerID else { break }
            try engine.makeMove(on: &round, playerID: playerID)
        }

        #expect(round.isComplete, "Hand \(hand + 1) should complete")

        players = round.playerStates.map(\.player)

        if players.contains(where: { $0.score >= targetScore }) {
            break
        }
    }

    #expect(Bool(true), "Multi-hand simulation completed without errors")
}

// MARK: - Edge Case Tests

@Test
func spadesBreakWhenTrumping() throws {
    var round: Round = try makeRoundAfterBidding()
    #expect(round.spadesBroken == false)

    let engine: AIEngine = AIEngine(difficulty: .easy)
    var spadeBroken: Bool = false

    while !round.isComplete && !spadeBroken {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
        spadeBroken = round.spadesBroken
    }
}

@Test
func logTrimming() throws {
    var round: Round = try makeRoundAfterBidding()

    for _ in 0..<150 {
        round.log.addAction(.init(
            playerID: "p1",
            decision: .playedCard(cardId: 0)
        ))
    }

    #expect(round.log.actions.count == Round.maxLogActions)
}

@Test
func handCompleteState() throws {
    var round: Round = try makeReadyRound()
    let engine: AIEngine = AIEngine(difficulty: .easy)

    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(round.state.isComplete)
    #expect(round.currentPlayerID == nil)
    #expect(round.currentPlayer == nil)
}

@Test
func cannotPlayAfterComplete() throws {
    var round: Round = try makeReadyRound()
    let engine: AIEngine = AIEngine(difficulty: .easy)

    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(throws: SpadesModelError.handAlreadyComplete) {
        try round.playCard(playerID: "p1", cardID: 0)
    }
}

// MARK: - Suit and Rank Tests

@Test
func suitProperties() {
    #expect(Suit.spades.isTrump)
    #expect(!Suit.hearts.isTrump)
    #expect(!Suit.diamonds.isTrump)
    #expect(!Suit.clubs.isTrump)

    #expect(Suit.spades.displayableName == "Spades")
    #expect(Suit.hearts.displayableName == "Hearts")
}

@Test
func rankComparison() {
    #expect(Rank.ace > Rank.king)
    #expect(Rank.king > Rank.queen)
    #expect(Rank.two < Rank.three)
    #expect(Rank.ten < Rank.jack)
}

@Test
func rankDisplayNames() {
    #expect(Rank.ace.displayableName == "Ace")
    #expect(Rank.king.displayableName == "King")
    #expect(Rank.ten.displayableName == "10")
    #expect(Rank.two.displayableName == "2")
}

@Test
func cardDisplayName() {
    let card: Card = Card(id: 0, suit: .spades, rank: .ace)
    #expect(card.displayableName == "Ace of Spades")
    #expect(card.logValue == "A♠")
}

// MARK: - Rule Options Tests

@Test
func defaultRuleOptions() {
    let options: RuleOptions = .classic
    #expect(options.penalizeFailedBid == true)
    #expect(options.bagPenaltyThreshold == 10)
    #expect(options.bagPenaltyAmount == 100)
    #expect(options.scoreLimit == 500)
    #expect(options.nilAllowed == true)
    #expect(options.nilPoints == 100)
    #expect(options.blindNil == .never)
}

@Test
func customRuleOptions() throws {
    let options: RuleOptions = RuleOptions(
        penalizeFailedBid: false,
        bagPenaltyThreshold: 5,
        bagPenaltyAmount: 50,
        scoreLimit: 200,
        nilAllowed: false,
        nilPoints: 50,
        blindNil: .anytime
    )

    var round: Round = try Round(
        ruleOptions: options,
        players: makePlayers()
    )

    #expect(round.ruleOptions.penalizeFailedBid == false)
    #expect(round.ruleOptions.bagPenaltyThreshold == 5)
    #expect(round.ruleOptions.scoreLimit == 200)
    #expect(round.ruleOptions.nilAllowed == false)
    #expect(round.ruleOptions.blindNil == .anytime)

    let engine: AIEngine = AIEngine(difficulty: .easy)
    while !round.isComplete {
        guard let playerID: PlayerID = round.currentPlayerID else { break }
        try engine.makeMove(on: &round, playerID: playerID)
    }

    #expect(round.isComplete)
}

@Test
func successfulNilScoring() throws {
    var round: Round = try makeReadyRound()
    try round.placeBid(playerID: "p2", bid: 0)
    try round.placeBid(playerID: "p3", bid: 4)
    try round.placeBid(playerID: "p4", bid: 4)
    try round.placeBid(playerID: "p1", bid: 5)

    round.playerStates[1].tricksWon = 0
    round.playerStates[1].hand = []
    round.playerStates[0].hand = []
    round.playerStates[2].hand = []
    round.playerStates[3].hand = []
    round.calculateScores()
    round.finalizeHand()

    #expect(round.playerStates[1].player.score == 100)
}

@Test
func failedNilScoring() throws {
    var round: Round = try makeReadyRound()
    try round.placeBid(playerID: "p2", bid: 0)
    try round.placeBid(playerID: "p3", bid: 4)
    try round.placeBid(playerID: "p4", bid: 4)
    try round.placeBid(playerID: "p1", bid: 5)

    round.playerStates[1].tricksWon = 2
    round.playerStates[1].hand = []
    round.playerStates[0].hand = []
    round.playerStates[2].hand = []
    round.playerStates[3].hand = []
    round.calculateScores()

    #expect(round.playerStates[1].player.score == -100)
    #expect(round.playerStates[1].player.bags == 2)
}

@Test
func blindNilScoring() throws {
    var round: Round = try Round(
        ruleOptions: .init(blindNil: .anytime),
        players: makePlayers()
    )
    try round.placeBlindNil(playerID: "p2")
    try round.placeBid(playerID: "p3", bid: 4)
    try round.placeBid(playerID: "p4", bid: 4)
    try round.placeBid(playerID: "p1", bid: 5)

    #expect(round.playerStates[1].isBlindNil == true)
    #expect(round.playerStates[1].bid == 0)

    round.playerStates[1].tricksWon = 0
    for i in 0..<4 { round.playerStates[i].hand = [] }
    round.calculateScores()

    #expect(round.playerStates[1].player.score == 200)
}

@Test
func blindNilRejectedByDefault() throws {
    var round: Round = try makeReadyRound()

    #expect(throws: SpadesModelError.blindNilNotAllowed) {
        try round.placeBlindNil(playerID: "p2")
    }
}

@Test
func blindNilWhenBehind() throws {
    var players: [Player] = makePlayers()
    players[0].score = 0
    players[1].score = 0
    players[2].score = 250
    players[3].score = 100

    var round: Round = try Round(
        ruleOptions: .init(blindNil: .whenBehindBy(points: 200)),
        players: players
    )

    #expect(round.canPlaceBlindNil(playerID: "p2") == true)
    try round.placeBlindNil(playerID: "p2")
    #expect(round.playerStates[1].isBlindNil == true)
}

@Test
func scoreLimitEndsGame() throws {
    var players: [Player] = makePlayers()
    players[0].score = 480

    var round: Round = try Round(
        ruleOptions: .init(scoreLimit: 500),
        players: players
    )
    try round.placeBid(playerID: "p2", bid: 3)
    try round.placeBid(playerID: "p3", bid: 3)
    try round.placeBid(playerID: "p4", bid: 3)
    try round.placeBid(playerID: "p1", bid: 4)

    round.playerStates[0].tricksWon = 4
    for i in 0..<4 { round.playerStates[i].hand = [] }
    round.calculateScores()
    round.finalizeHand()

    #expect(round.isGameComplete)
    if case .gameComplete(let winnerID) = round.state {
        #expect(winnerID == "p1")
    } else {
        Issue.record("Expected gameComplete")
    }
}

@Test
func nextRoundReturnsNilWhenGameOver() throws {
    var players: [Player] = makePlayers()
    players[0].score = 520

    let previous: Round = try Round(
        ruleOptions: .init(scoreLimit: 500),
        players: players
    )

    let next: Round? = try Round.nextRound(previous: previous)
    #expect(next == nil)
}

@Test
func nextRoundCarriesScores() throws {
    var players: [Player] = makePlayers()
    players[0].score = 40
    players[0].bags = 3

    let previous: Round = try Round(players: players)
    let next: Round? = try Round.nextRound(previous: previous)

    #expect(next != nil)
    #expect(next?.playerStates[0].player.score == 40)
    #expect(next?.playerStates[0].player.bags == 3)
    #expect(next?.dealerIndex == 1)
}

// MARK: - Round makeAIMove Extension

@Test
func roundMakeAIMove() throws {
    var round: Round = try makeReadyRound()

    try round.makeAIMove(difficulty: .easy)

    guard case .bidding = round.state else {
        #expect(round.playerStates.contains(where: { $0.bid != nil }))
        return
    }
}
