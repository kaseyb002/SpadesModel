import Foundation

extension Round {
    mutating func calculateScores() {
        switch mode {
        case .cutthroat:
            calculateCutthroatScores()
        case .partnership:
            calculatePartnershipScores()
        }
    }

    private mutating func calculateCutthroatScores() {
        for index in playerStates.indices {
            guard let bid: Int = playerStates[index].bid else { continue }
            let tricks: Int = playerStates[index].tricksWon

            if bid == 0 {
                let nilPoints: Int = playerStates[index].isBlindNil
                    ? ruleOptions.nilPoints * 2
                    : ruleOptions.nilPoints
                let earned: Int = tricks == 0 ? nilPoints : -nilPoints
                playerStates[index].player.score += earned
                if tricks > 0 { playerStates[index].player.bags += tricks }
                logPlayerScore(index: index, earned: earned)
                applyPlayerBagPenalties(at: index)
            } else {
                scoreIndividualContract(at: index, bid: bid, tricks: tricks)
            }
        }
    }

    private mutating func calculatePartnershipScores() {
        for partnershipIndex in partnerships.indices {
            let memberIndices: [Int] = partnerships[partnershipIndex].playerIDs.compactMap {
                playerStateIndex(for: $0)
            }
            guard memberIndices.count == 2 else { continue }

            let contractBid: Int = memberIndices.reduce(0) { total, index in
                let bid: Int = playerStates[index].bid ?? 0
                return total + (bid > 0 ? bid : 0)
            }
            let teamTricks: Int = memberIndices.reduce(0) {
                $0 + playerStates[$1].tricksWon
            }

            var earned: Int = 0
            if teamTricks >= contractBid {
                let overtricks: Int = teamTricks - contractBid
                earned += contractBid * 10 + overtricks
                partnerships[partnershipIndex].bags += overtricks
            } else if ruleOptions.penalizeFailedBid {
                earned -= contractBid * 10
            }

            for index in memberIndices where playerStates[index].bid == 0 {
                let nilPoints: Int = playerStates[index].isBlindNil
                    ? ruleOptions.nilPoints * 2
                    : ruleOptions.nilPoints
                earned += playerStates[index].tricksWon == 0 ? nilPoints : -nilPoints
            }

            partnerships[partnershipIndex].score += earned
            log.addAction(.init(
                playerID: partnerships[partnershipIndex].playerIDs[0],
                decision: .partnershipScored(
                    partnershipId: partnerships[partnershipIndex].id,
                    earned: earned,
                    newScore: partnerships[partnershipIndex].score
                )
            ))
            applyPartnershipBagPenalties(at: partnershipIndex)
        }
    }

    private mutating func scoreIndividualContract(at index: Int, bid: Int, tricks: Int) {
        let earned: Int
        if tricks >= bid {
            let overtricks: Int = tricks - bid
            earned = bid * 10 + overtricks
            playerStates[index].player.bags += overtricks
        } else {
            earned = ruleOptions.penalizeFailedBid ? -(bid * 10) : 0
        }
        playerStates[index].player.score += earned
        logPlayerScore(index: index, earned: earned)
        applyPlayerBagPenalties(at: index)
    }

    private mutating func logPlayerScore(index: Int, earned: Int) {
        log.addAction(.init(
            playerID: playerStates[index].player.id,
            decision: .scoredPoints(
                earned: earned,
                newScore: playerStates[index].player.score
            )
        ))
    }

    private mutating func applyPlayerBagPenalties(at index: Int) {
        guard ruleOptions.bagPenaltyThreshold > 0 else { return }
        while playerStates[index].player.bags >= ruleOptions.bagPenaltyThreshold {
            playerStates[index].player.bags -= ruleOptions.bagPenaltyThreshold
            playerStates[index].player.score -= ruleOptions.bagPenaltyAmount
            logBagPenalty(playerID: playerStates[index].player.id)
        }
    }

    private mutating func applyPartnershipBagPenalties(at index: Int) {
        guard ruleOptions.bagPenaltyThreshold > 0 else { return }
        while partnerships[index].bags >= ruleOptions.bagPenaltyThreshold {
            partnerships[index].bags -= ruleOptions.bagPenaltyThreshold
            partnerships[index].score -= ruleOptions.bagPenaltyAmount
            log.addAction(.init(
                playerID: partnerships[index].playerIDs[0],
                decision: .partnershipBagPenalty(
                    partnershipId: partnerships[index].id,
                    bags: ruleOptions.bagPenaltyThreshold,
                    penalty: ruleOptions.bagPenaltyAmount
                )
            ))
        }
    }

    private mutating func logBagPenalty(playerID: PlayerID) {
        log.addAction(.init(
            playerID: playerID,
            decision: .bagPenalty(
                bags: ruleOptions.bagPenaltyThreshold,
                penalty: ruleOptions.bagPenaltyAmount
            )
        ))
    }
}
