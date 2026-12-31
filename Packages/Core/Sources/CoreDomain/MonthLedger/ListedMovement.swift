public struct ListedMovement: Equatable, Sendable {
    public let movement: Movement
    public let category: Category?
    public let account: Account

    public init(movement: Movement, category: Category?, account: Account) {
        self.movement = movement
        self.category = category
        self.account = account
    }
}
