public struct Movement: Hashable, Sendable {
    public let id: MovementID
    public let type: MovementType
    public let amount: Amount
    public let description: String
    public let occurredAt: OccurredAt
    public let accountID: AccountID
    public let categoryID: CategoryID?

    public init(id: MovementID, _ insert: MovementInsert) {
        self.id = id
        type = insert.type
        amount = insert.amount
        description = insert.description
        occurredAt = insert.occurredAt
        accountID = insert.accountID
        categoryID = insert.categoryID
    }
}
