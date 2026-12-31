import Foundation

public struct Movement: Hashable, Sendable {
    public let id: MovementID
    public let type: MovementType
    public let amount: Amount
    public let description: String
    public let occurredAt: OccurredAt
    public let accountID: AccountID
    public let categoryID: CategoryID?

    /// A stored Movement, as it was. What a person asks to save now uses `init(recording:now:in:)`.
    public init(
        id: MovementID,
        type: MovementType,
        amount: Amount,
        description: String,
        occurredAt: OccurredAt,
        accountID: AccountID,
        categoryID: CategoryID?
    ) {
        self.id = id
        self.type = type
        self.amount = amount
        self.description = description
        self.occurredAt = occurredAt
        self.accountID = accountID
        self.categoryID = categoryID
    }
}

extension Movement {
    public init(recording draft: MovementDraft, now: Date, in timeZone: TimeZone) throws(DomainError) {
        guard draft.amount != .zero else { throw DomainError.zeroAmount }
        let time = draft.undoneOccurredAt ?? OccurredAt(now, in: timeZone)
        let today = Day(now, in: timeZone)
        let day = draft.day ?? today
        guard day <= today else { throw DomainError.occurredAfterToday }
        self.init(
            id: draft.id,
            type: draft.type,
            amount: draft.amount,
            description: draft.note.text,
            occurredAt: OccurredAt(
                month: day.month, day: day.number, hour: time.hour, minute: time.minute, second: time.second),
            accountID: draft.accountID,
            categoryID: draft.categoryID
        )
    }
}
