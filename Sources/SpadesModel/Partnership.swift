import Foundation

public typealias PartnershipID = String

public struct Partnership: Equatable, Codable, Sendable, Identifiable {
    public let id: PartnershipID
    public let playerIDs: [PlayerID]
    public var score: Int
    public var bags: Int

    public init(
        id: PartnershipID,
        playerIDs: [PlayerID],
        score: Int = 0,
        bags: Int = 0
    ) {
        self.id = id
        self.playerIDs = playerIDs
        self.score = score
        self.bags = bags
    }

    public func contains(playerID: PlayerID) -> Bool {
        playerIDs.contains(playerID)
    }
}
