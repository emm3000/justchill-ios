import Foundation

/// What a person changed in a stored Movement and has not saved. Nil is a value that nobody touched.
/// `docs/product/edit-movement.md`, "The rules".
public struct MovementChange: Hashable, Sendable {
    /// The type and the Category change together, so a Movement and its Category never disagree (ADR 008).
    public struct Filing: Hashable, Sendable {
        public let type: MovementType
        /// Nil for "sin categoría".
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

    /// Without the values that `stored` already has: those are no change.
    public func differing(from stored: Movement) -> MovementChange {
        var difference = self
        if amount == stored.amount { difference.amount = nil }
        if filing == Filing(type: stored.type, categoryID: stored.categoryID) { difference.filing = nil }
        if accountID == stored.accountID { difference.accountID = nil }
        if day == Day(stored.occurredAt) { difference.day = nil }
        // A note loses the spaces at its ends when it is closed, and a stored one can have them.
        if note?.text == stored.description.trimmingCharacters(in: .whitespacesAndNewlines) { difference.note = nil }
        return difference
    }
}
