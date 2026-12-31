import Foundation

public struct Category: Hashable, Identifiable, Sendable {
    public let id: CategoryID
    public let name: String
    public let iconID: String
    public let colorID: String
    public let type: CategoryType
    public let createdAt: Date

    public init(
        id: CategoryID,
        name: String,
        iconID: String,
        colorID: String,
        type: CategoryType,
        createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.iconID = iconID
        self.colorID = colorID
        self.type = type
        self.createdAt = createdAt
    }
}
