import Foundation

extension Round {
    mutating func calculateScores() {
        for i in 0..<playerStates.count {
            guard let bid: Int = playerStates[i].bid else { continue }

            let tricks: Int = playerStates[i].tricksWon

            if bid == 0 {
                scoreNilBid(at: i, tricks: tricks)
            } else if tricks >= bid {
                scoreMadeBid(at: i, bid: bid, tricks: tricks)
            } else {
                scoreFailedBid(at: i, bid: bid)
            }
        }
    }

    private mutating func scoreNilBid(at index: Int, tricks: Int) {
        let isBlind: Bool = playerStates[index].isBlindNil
        let points: Int = isBlind
            ? ruleOptions.nilPoints * 2
            : ruleOptions.nilPoints

        if tricks == 0 {
            playerStates[index].player.score += points
            log.addAction(.init(
                playerID: playerStates[index].player.id,
                decision: .scoredPoints(
                    earned: points,
                    newScore: playerStates[index].player.score
                )
            ))
        } else {
            playerStates[index].player.score -= points
            playerStates[index].player.bags += tricks
            log.addAction(.init(
                playerID: playerStates[index].player.id,
                decision: .scoredPoints(
                    earned: -points,
                    newScore: playerStates[index].player.score
                )
            ))
            applyBagPenalties(at: index)
        }
    }

    private mutating func scoreMadeBid(at index: Int, bid: Int, tricks: Int) {
        let overtricks: Int = tricks - bid
        let basePoints: Int = bid * 10
        playerStates[index].player.score += basePoints + overtricks
        playerStates[index].player.bags += overtricks

        log.addAction(.init(
            playerID: playerStates[index].player.id,
            decision: .scoredPoints(
                earned: basePoints + overtricks,
                newScore: playerStates[index].player.score
            )
        ))

        applyBagPenalties(at: index)
    }

    private mutating func scoreFailedBid(at index: Int, bid: Int) {
        if ruleOptions.penalizeFailedBid {
            playerStates[index].player.score -= bid * 10
        }

        log.addAction(.init(
            playerID: playerStates[index].player.id,
            decision: .scoredPoints(
                earned: ruleOptions.penalizeFailedBid ? -(bid * 10) : 0,
                newScore: playerStates[index].player.score
            )
        ))
    }

    private mutating func applyBagPenalties(at index: Int) {
        guard ruleOptions.bagPenaltyThreshold > 0 else { return }

        while playerStates[index].player.bags >= ruleOptions.bagPenaltyThreshold {
            playerStates[index].player.bags -= ruleOptions.bagPenaltyThreshold
            playerStates[index].player.score -= ruleOptions.bagPenaltyAmount

            log.addAction(.init(
                playerID: playerStates[index].player.id,
                decision: .bagPenalty(
                    bags: ruleOptions.bagPenaltyThreshold,
                    penalty: ruleOptions.bagPenaltyAmount
                )
            ))
        }
    }
}
