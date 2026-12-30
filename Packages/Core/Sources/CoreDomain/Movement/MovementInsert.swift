public struct MovementInsert: Hashable, Sendable {
    public let type: MovementType
    public let amount: Amount
    public let description: String
    public let occurredAt: OccurredAt
    public let accountID: AccountID
    public let categoryID: CategoryID?

    public init(
        type: MovementType,
        amount: Amount,
        description: String,
        occurredAt: OccurredAt,
        accountID: AccountID,
        categoryID: CategoryID?
    ) {
        self.type = type
        self.amount = amount
        self.description = description
        self.occurredAt = occurredAt
        self.accountID = accountID
        self.categoryID = categoryID
    }
}
