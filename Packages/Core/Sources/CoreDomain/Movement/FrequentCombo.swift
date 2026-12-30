public struct FrequentCombo: Hashable, Sendable {
    public let accountID: AccountID
    public let categoryID: CategoryID
    public let type: MovementType

    public init(accountID: AccountID, categoryID: CategoryID, type: MovementType) {
        self.accountID = accountID
        self.categoryID = categoryID
        self.type = type
    }
}
