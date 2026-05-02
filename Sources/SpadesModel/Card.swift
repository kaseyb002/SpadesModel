import Foundation

public typealias CardID = Int

public struct Card: Equatable, Codable, Sendable, Identifiable {
    public let id: CardID
    public let suit: Suit
    public let rank: Rank

    public init(id: CardID, suit: Suit, rank: Rank) {
        self.id = id
        self.suit = suit
        self.rank = rank
    }

    public var logValue: String {
        "\(rank.logValue)\(suit.logValue)"
    }

    public var displayableName: String {
        "\(rank.displayableName) of \(suit.displayableName)"
    }
}

// MARK: - Deck Generation

extension [Card] {
    public static func standardDeck() -> [Card] {
        var cards: [Card] = []
        var nextID: CardID = 0
        for suit in Suit.allCases {
            for rank in Rank.allCases {
                cards.append(Card(id: nextID, suit: suit, rank: rank))
                nextID += 1
            }
        }
        return cards
    }

    /// Builds a deck adjusted for the given player count by removing lowest
    /// non-spade cards so the deck divides evenly.
    public static func deck(for playerCount: Int) -> [Card] {
        var cards: [Card] = standardDeck()
        let remainder: Int = cards.count % playerCount

        if remainder > 0 {
            let removable: [Card] = cards
                .filter { !$0.suit.isTrump }
                .sorted { a, b in
                    if a.rank != b.rank { return a.rank < b.rank }
                    return suitRemovalOrder(a.suit) < suitRemovalOrder(b.suit)
                }

            let toRemove: Set<CardID> = Set(removable.prefix(remainder).map(\.id))
            cards.removeAll { toRemove.contains($0.id) }
        }

        return cards
    }

    private static func suitRemovalOrder(_ suit: Suit) -> Int {
        switch suit {
        case .clubs: 0
        case .diamonds: 1
        case .hearts: 2
        case .spades: 3
        }
    }

    public var logValue: String {
        map(\.logValue).joined(separator: ", ")
    }
}
