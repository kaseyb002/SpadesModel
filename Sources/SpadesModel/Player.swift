import Foundation

public typealias PlayerID = String

public struct Player: Equatable, Codable, Sendable, Identifiable {
    public let id: PlayerID
    public var name: String
    public var imageURL: URL?
    public var score: Int
    public var bags: Int

    public enum CodingKeys: String, CodingKey {
        case id
        case name
        case imageURL = "imageUrl"
        case score
        case bags
    }

    public init(
        id: PlayerID,
        name: String,
        imageURL: URL? = nil,
        score: Int = 0,
        bags: Int = 0
    ) {
        self.id = id
        self.name = name
        self.imageURL = imageURL
        self.score = score
        self.bags = bags
    }
}
