import Foundation

public struct MovementChange: Hashable, Sendable {
    public struct Filing: Hashable, Sendable {
        public let type: MovementType
        public let categoryID: CategoryID?

        public init(type: MovementType, categoryID: CategoryID?) {
            self.type = type
            self.categoryID = categoryID
        }
    }

    public var amount: Amount?
    public var filing: Filing?
    public var accountID: AccountID?
    public var day: Day?
    public var note: Note?

    public init() {}

    public var isEmpty: Bool {
        self == MovementChange()
    }

    public func differing(from stored: Movement) -> MovementChange {
        var difference = self
        if amount == stored.amount { difference.amount = nil }
        if filing == Filing(type: stored.type, categoryID: stored.categoryID) { difference.filing = nil }
        if accountID == stored.accountID { difference.accountID = nil }
        if day == Day(stored.occurredAt) { difference.day = nil }
        if note?.text == stored.description.trimmingCharacters(in: .whitespacesAndNewlines) { difference.note = nil }
        return difference
    }
}
