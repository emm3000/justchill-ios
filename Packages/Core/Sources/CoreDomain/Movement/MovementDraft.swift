/// What the amount pad has collected when the person taps to save.
public struct MovementDraft: Hashable, Sendable {
    public let id: MovementID
    public let type: MovementType
    public let amount: Amount
    public let accountID: AccountID
    public let categoryID: CategoryID?
    public let note: Note
    /// Nil until the person picks a day: the Movement then takes the day it is saved.
    public let day: Day?

    public init(
        id: MovementID,
        type: MovementType,
        amount: Amount,
        accountID: AccountID,
        categoryID: CategoryID?,
        note: Note,
        day: Day?
    ) {
        self.id = id
        self.type = type
        self.amount = amount
        self.accountID = accountID
        self.categoryID = categoryID
        self.note = note
        self.day = day
    }
}
