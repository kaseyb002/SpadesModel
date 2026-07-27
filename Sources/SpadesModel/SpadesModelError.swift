import Foundation

public enum SpadesModelError: Error, Equatable, Sendable {
    case notEnoughPlayers
    case tooManyPlayers
    case notInBiddingPhase
    case notInPlayingPhase
    case notYourTurn
    case invalidBid
    case nilNotAllowed
    case blindNilNotAllowed
    case playerNotFound
    case cardNotInHand
    case cardNotPlayable
    case mustFollowSuit
    case spadesNotBroken
    case handAlreadyComplete
}
