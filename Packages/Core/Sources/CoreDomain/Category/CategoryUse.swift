import Foundation

public struct CategoryUse: Hashable, Sendable {
    public let categoryID: CategoryID
    public let occurredAt: OccurredAt
    public let savedAt: Date

    public init(categoryID: CategoryID, occurredAt: OccurredAt, savedAt: Date) {
        self.categoryID = categoryID
        self.occurredAt = occurredAt
        self.savedAt = savedAt
    }
}
