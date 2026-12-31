/// A Movement with what its row names: its Category and its Account.
public struct ListedMovement: Equatable, Sendable {
    public let movement: Movement
    /// Nil when the Movement is Uncategorized or its Category was deleted.
    public let category: Category?
    /// Kept after the Account is deleted.
    public let account: Account

    public init(movement: Movement, category: Category?, account: Account) {
        self.movement = movement
        self.category = category
        self.account = account
    }
}
