public struct MovementDraft: Hashable, Sendable {
    public let id: MovementID
    public let type: MovementType
    public let amount: Amount
    public let accountID: AccountID
    public let categoryID: CategoryID?
    public let note: Note
    public let day: Day?
    public let undoneOccurredAt: OccurredAt?

    public init(
        id: MovementID,
        type: MovementType,
        amount: Amount,
        accountID: AccountID,
        categoryID: CategoryID?,
        note: Note,
        day: Day?,
        undoneOccurredAt: OccurredAt? = nil
    ) {
        self.id = id
        self.type = type
        self.amount = amount
        self.accountID = accountID
        self.categoryID = categoryID
        self.note = note
        self.day = day
        self.undoneOccurredAt = undoneOccurredAt
    }
}
