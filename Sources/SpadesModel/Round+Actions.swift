import Foundation

// MARK: - Player Actions

extension Round {

    // MARK: - Place Bid

    public mutating func placeBid(playerID: PlayerID, bid: Int) throws {
        guard case .bidding(let expectedID) = state else {
            throw SpadesModelError.notInBiddingPhase
        }
        guard playerID == expectedID else {
            throw SpadesModelError.notYourTurn
        }
        guard bid >= 1 && bid <= tricksPerHand else {
            throw SpadesModelError.invalidBid
        }
        guard let psIndex: Int = playerStateIndex(for: playerID) else {
            throw SpadesModelError.playerNotFound
        }

        playerStates[psIndex].bid = bid

        log.addAction(.init(
            playerID: playerID,
            decision: .placedBid(amount: bid)
        ))

        let nextBidderIndex: Int = (psIndex + 1) % playerStates.count
        if playerStates[nextBidderIndex].bid == nil {
            state = .bidding(playerID: playerStates[nextBidderIndex].player.id)
        } else {
            let leaderIndex: Int = (dealerIndex + 1) % playerStates.count
            state = .playing(playerID: playerStates[leaderIndex].player.id)
        }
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
            decision: .playedCard(cardID: cardID)
        ))

        if currentTrick.count == playerStates.count {
            resolveTrick()
        } else {
            let nextIndex: Int = (psIndex + 1) % playerStates.count
            state = .playing(playerID: playerStates[nextIndex].player.id)
        }
    }
}

// MARK: - Internal Helpers

extension Round {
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
            state = .handComplete
            ended = .now
        } else {
            state = .playing(playerID: winningPlay.playerID)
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
