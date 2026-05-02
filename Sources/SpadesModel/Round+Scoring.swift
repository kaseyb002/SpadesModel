import Foundation

extension Round {
    mutating func calculateScores() {
        for i in 0..<playerStates.count {
            guard let bid: Int = playerStates[i].bid else { continue }

            let tricks: Int = playerStates[i].tricksWon

            if tricks >= bid {
                let overtricks: Int = tricks - bid
                let basePoints: Int = bid * 10
                playerStates[i].player.score += basePoints + overtricks
                playerStates[i].player.bags += overtricks

                log.addAction(.init(
                    playerID: playerStates[i].player.id,
                    decision: .scoredPoints(
                        earned: basePoints + overtricks,
                        newScore: playerStates[i].player.score
                    )
                ))

                if ruleOptions.bagPenaltyThreshold > 0 {
                    while playerStates[i].player.bags >= ruleOptions.bagPenaltyThreshold {
                        playerStates[i].player.bags -= ruleOptions.bagPenaltyThreshold
                        playerStates[i].player.score -= ruleOptions.bagPenaltyAmount

                        log.addAction(.init(
                            playerID: playerStates[i].player.id,
                            decision: .bagPenalty(
                                bags: ruleOptions.bagPenaltyThreshold,
                                penalty: ruleOptions.bagPenaltyAmount
                            )
                        ))
                    }
                }
            } else {
                if ruleOptions.penalizeFailedBid {
                    playerStates[i].player.score -= bid * 10
                }

                log.addAction(.init(
                    playerID: playerStates[i].player.id,
                    decision: .scoredPoints(
                        earned: ruleOptions.penalizeFailedBid ? -(bid * 10) : 0,
                        newScore: playerStates[i].player.score
                    )
                ))
            }
        }
    }
}
