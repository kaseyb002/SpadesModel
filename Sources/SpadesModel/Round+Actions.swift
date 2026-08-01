import Foundation

// MARK: - Player Actions

extension Round {

    // MARK: - Place Bid

    /// Places a standard bid (`1...tricksPerHand`) or nil (`0` when `ruleOptions.nilAllowed`).
    public mutating func placeBid(playerID: PlayerID, bid: Int) throws {
        guard case .bidding(let expectedID) = state else {
            throw SpadesModelError.notInBiddingPhase
        }
        guard playerID == expectedID else {
            throw SpadesModelError.notYourTurn
        }
        guard let psIndex: Int = playerStateIndex(for: playerID) else {
            throw SpadesModelError.playerNotFound
        }

        if bid == 0 {
            guard ruleOptions.nilAllowed else {
                throw SpadesModelError.nilNotAllowed
            }
        } else {
            guard bid >= 1 && bid <= tricksPerHand else {
                throw SpadesModelError.invalidBid
            }
        }

        playerStates[psIndex].bid = bid
        playerStates[psIndex].isBlindNil = false

        log.addAction(.init(
            playerID: playerID,
            decision: .placedBid(amount: bid)
        ))

        advanceAfterBid(from: psIndex)
    }

    /// Places a blind nil bid when allowed by `ruleOptions.blindNil`.
    public mutating func placeBlindNil(playerID: PlayerID) throws {
        guard case .bidding(let expectedID) = state else {
            throw SpadesModelError.notInBiddingPhase
        }
        guard playerID == expectedID else {
            throw SpadesModelError.notYourTurn
        }
        guard canPlaceBlindNil(playerID: playerID) else {
            throw SpadesModelError.blindNilNotAllowed
        }
        guard let psIndex: Int = playerStateIndex(for: playerID) else {
            throw SpadesModelError.playerNotFound
        }

        playerStates[psIndex].bid = 0
        playerStates[psIndex].isBlindNil = true

        log.addAction(.init(
            playerID: playerID,
            decision: .placedBlindNil
        ))

        advanceAfterBid(from: psIndex)
    }

    // MARK: - Play Card

    public mutating func playCard(playerID: PlayerID, cardID: CardID) throws {
        guard !isComplete else { throw SpadesModelError.handAlreadyComplete }
        guard case .playing(let expectedID) = state else {
            throw SpadesModelError.notInPlayingPhase
        }
        guard playerID == expectedID else {
            throw SpadesModelError.notYourTurn
        }
        guard let psIndex: Int = playerStateIndex(for: playerID) else {
            throw SpadesModelError.playerNotFound
        }
        guard playerStates[psIndex].hand.contains(cardID) else {
            throw SpadesModelError.cardNotInHand
        }
        guard let card: Card = cardsMap[cardID] else {
            throw SpadesModelError.cardNotInHand
        }

        let hand: [CardID] = playerStates[psIndex].hand
        let isLeading: Bool = currentTrick.isEmpty

        if isLeading {
            if card.suit == .spades && !spadesBroken {
                let hasNonSpade: Bool = hand.contains { id in
                    cardsMap[id]?.suit != .spades
                }
                if hasNonSpade {
                    throw SpadesModelError.spadesNotBroken
                }
            }
        } else {
            guard let leadPlay: TrickPlay = currentTrick.first,
                  let leadCard: Card = cardsMap[leadPlay.cardID] else {
                throw SpadesModelError.cardNotPlayable
            }
            let leadSuit: Suit = leadCard.suit

            if card.suit != leadSuit {
                let hasLeadSuit: Bool = hand.contains { id in
                    cardsMap[id]?.suit == leadSuit
                }
                if hasLeadSuit {
                    throw SpadesModelError.mustFollowSuit
                }
            }
        }

        playerStates[psIndex].hand.removeAll { $0 == cardID }

        if card.suit == .spades && !spadesBroken {
            spadesBroken = true
        }

        currentTrick.append(TrickPlay(playerID: playerID, cardID: cardID))

        log.addAction(.init(
            playerID: playerID,
            decision: .playedCard(cardId: cardID)
        ))

        if currentTrick.count == playerStates.count {
            resolveTrick()
        } else {
            let nextIndex: Int = (psIndex + 1) % playerStates.count
            state = .playing(playerId: playerStates[nextIndex].player.id)
        }
    }
}

// MARK: - Internal Helpers

extension Round {
    mutating func advanceAfterBid(from psIndex: Int) {
        let nextBidderIndex: Int = (psIndex + 1) % playerStates.count
        if playerStates[nextBidderIndex].bid == nil {
            state = .bidding(playerId: playerStates[nextBidderIndex].player.id)
        } else {
            let leaderIndex: Int = (dealerIndex + 1) % playerStates.count
            state = .playing(playerId: playerStates[leaderIndex].player.id)
        }
    }

    mutating func resolveTrick() {
        guard let leadPlay: TrickPlay = currentTrick.first,
              let leadCard: Card = cardsMap[leadPlay.cardID] else { return }

        let leadSuit: Suit = leadCard.suit
        var winningPlay: TrickPlay = leadPlay
        var winningCard: Card = leadCard

        for play in currentTrick.dropFirst() {
            guard let card: Card = cardsMap[play.cardID] else { continue }
            if beats(card, beats: winningCard, leadSuit: leadSuit) {
                winningPlay = play
                winningCard = card
            }
        }

        let completed: CompletedTrick = CompletedTrick(
            plays: currentTrick,
            winnerID: winningPlay.playerID,
            leadSuit: leadSuit
        )
        completedTricks.append(completed)

        if let winnerIndex: Int = playerStateIndex(for: winningPlay.playerID) {
            playerStates[winnerIndex].tricksWon += 1
        }

        log.addAction(.init(
            playerID: winningPlay.playerID,
            decision: .wonTrick(trickNumber: completedTricks.count)
        ))

        currentTrick = []

        let allCardsPlayed: Bool = playerStates.allSatisfy { $0.hand.isEmpty }
        if allCardsPlayed {
            calculateScores()
            finalizeHand()
        } else {
            state = .playing(playerId: winningPlay.playerID)
        }
    }

    mutating func finalizeHand() {
        ended = .now

        if let winner: GameWinner = gameWinnerMeetingScoreLimit() {
            state = .gameComplete(winner: winner)
            let winnerPlayerID: PlayerID
            let finalScore: Int
            switch winner {
            case .player(let playerID):
                winnerPlayerID = playerID
                finalScore = player(byID: playerID)?.score ?? 0
            case .partnership(let partnershipID):
                let partnership: Partnership? = partnership(byID: partnershipID)
                winnerPlayerID = partnership?.playerIDs.first ?? ""
                finalScore = partnership?.score ?? 0
            }
            log.addAction(.init(
                playerID: winnerPlayerID,
                decision: .gameWon(winner: winner, finalScore: finalScore)
            ))
        } else {
            state = .handComplete
        }
    }

    func beats(_ challenger: Card, beats current: Card, leadSuit: Suit) -> Bool {
        if challenger.suit == .spades && current.suit != .spades {
            return true
        }
        if challenger.suit != .spades && current.suit == .spades {
            return false
        }
        if challenger.suit == current.suit {
            return challenger.rank > current.rank
        }
        if current.suit == leadSuit && challenger.suit != leadSuit {
            return false
        }
        return false
    }
}
