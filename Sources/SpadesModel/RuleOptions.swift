import Foundation

public struct RuleOptions: Equatable, Codable, Sendable {
    /// When true, missing a standard bid costs `-10 × bid`.
    public var penalizeFailedBid: Bool

    /// Bags needed before applying `bagPenaltyAmount`. Use `0` to disable bag penalties.
    public var bagPenaltyThreshold: Int

    /// Points subtracted each time the bag threshold is reached.
    public var bagPenaltyAmount: Int

    /// First player to reach this score wins the game.
    public var scoreLimit: Int

    /// Whether a nil bid (0 tricks) is allowed.
    public var nilAllowed: Bool

    /// Points awarded for a successful nil / subtracted for a failed nil.
    /// Blind nil uses `nilPoints * 2`.
    public var nilPoints: Int

    /// When blind nil may be bid.
    public var blindNil: BlindNilPolicy

    public enum BlindNilPolicy: Equatable, Codable, Sendable {
        /// Blind nil is never offered.
        case never
        /// Blind nil may be bid on any hand.
        case anytime
        /// Blind nil only when the player trails the leader by at least this many points.
        case whenBehindBy(points: Int)
    }

    public init(
        penalizeFailedBid: Bool = true,
        bagPenaltyThreshold: Int = 10,
        bagPenaltyAmount: Int = 100,
        scoreLimit: Int = 500,
        nilAllowed: Bool = true,
        nilPoints: Int = 100,
        blindNil: BlindNilPolicy = .never
    ) {
        self.penalizeFailedBid = penalizeFailedBid
        self.bagPenaltyThreshold = bagPenaltyThreshold
        self.bagPenaltyAmount = bagPenaltyAmount
        self.scoreLimit = scoreLimit
        self.nilAllowed = nilAllowed
        self.nilPoints = nilPoints
        self.blindNil = blindNil
    }

    public static let classic: RuleOptions = .init()

    public static let defaultScoreLimit: Int = 500
}
