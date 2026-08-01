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

    /// Three-player cutthroat removes the 2♣. Four-player partnership uses all 52 cards.
    public static func deck(for playerCount: Int) -> [Card] {
        let cards: [Card] = standardDeck()
        guard playerCount == 3 else { return cards }
        return cards.filter { $0.suit != .clubs || $0.rank != .two }
    }

    public var logValue: String {
        map(\.logValue).joined(separator: ", ")
    }
}
