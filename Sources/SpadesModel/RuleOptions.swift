import Foundation

public struct RuleOptions: Equatable, Codable, Sendable {
    public var penalizeFailedBid: Bool
    public var bagPenaltyThreshold: Int
    public var bagPenaltyAmount: Int

    public init(
        penalizeFailedBid: Bool = true,
        bagPenaltyThreshold: Int = 10,
        bagPenaltyAmount: Int = 100
    ) {
        self.penalizeFailedBid = penalizeFailedBid
        self.bagPenaltyThreshold = bagPenaltyThreshold
        self.bagPenaltyAmount = bagPenaltyAmount
    }

    public static let classic: RuleOptions = .init()
}
