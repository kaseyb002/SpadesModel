import Foundation

extension Round {
    public static func fake(
        id: String = UUID().uuidString,
        started: Date = .now,
        ruleOptions: RuleOptions = .classic,
        players: [Player] = [
            .fake(id: "p1", name: "Alice"),
            .fake(id: "p2", name: "Bob"),
            .fake(id: "p3", name: "Charlie"),
            .fake(id: "p4", name: "Diana"),
        ]
    ) throws -> Round {
        try Round(
            id: id,
            started: started,
            ruleOptions: ruleOptions,
            players: players
        )
    }

    public static func fakeCompleted(
        id: String = "completed-hand",
        started: Date = Date(timeIntervalSinceNow: -3600)
    ) throws -> Round {
        let players: [Player] = [
            .fake(id: "p1", name: "Alice"),
            .fake(id: "p2", name: "Bob"),
            .fake(id: "p3", name: "Charlie"),
            .fake(id: "p4", name: "Diana"),
        ]

        let deck: [Card] = [Card].deck(for: 4)
        var round: Round = try Round(
            id: id,
            started: started,
            players: players,
            cookedDeck: deck
        )

        for i in 0..<round.playerStates.count {
            let bid: Int = 3
            round.playerStates[i].bid = bid
        }

        round.playerStates[0].tricksWon = 4
        round.playerStates[1].tricksWon = 3
        round.playerStates[2].tricksWon = 3
        round.playerStates[3].tricksWon = 3

        round.partnerships[0].score = 61
        round.partnerships[0].bags = 1
        round.partnerships[1].score = 60

        for i in 0..<round.playerStates.count {
            round.playerStates[i].hand = []
        }

        round.log = .init(actions: [
            .init(playerID: "p1", decision: .placedBid(amount: 3),
                  timestamp: started.addingTimeInterval(10)),
            .init(playerID: "p2", decision: .placedBid(amount: 3),
                  timestamp: started.addingTimeInterval(15)),
            .init(playerID: "p3", decision: .placedBid(amount: 3),
                  timestamp: started.addingTimeInterval(20)),
            .init(playerID: "p4", decision: .placedBid(amount: 3),
                  timestamp: started.addingTimeInterval(25)),
            .init(playerID: "p1", decision: .partnershipScored(
                partnershipId: "partnership-1", earned: 61, newScore: 61
            ),
                  timestamp: started.addingTimeInterval(3500)),
            .init(playerID: "p2", decision: .partnershipScored(
                partnershipId: "partnership-2", earned: 60, newScore: 60
            ),
                  timestamp: started.addingTimeInterval(3500)),
        ])

        round.ended = started.addingTimeInterval(3600)
        round.state = .handComplete

        return round
    }
}
