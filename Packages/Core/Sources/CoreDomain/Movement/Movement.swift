import Foundation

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

extension Movement {
    /// Records what a person asks to save now. A stored row is a fact and uses `init(id:_:)`.
    public init(recording draft: MovementDraft, now: Date, in zone: TimeZone) throws(DomainError) {
        guard draft.amount != .zero else { throw DomainError.zeroAmount }
        let tap = OccurredAt(now, in: zone)
        let today = Day(now, in: zone)
        let day = draft.day ?? today
        guard day <= today else { throw DomainError.occurredAfterToday }
        self.init(
            id: draft.id,
            MovementInsert(
                type: draft.type,
                amount: draft.amount,
                description: draft.note.text,
                occurredAt: OccurredAt(
                    month: day.month, day: day.number, hour: tap.hour, minute: tap.minute, second: tap.second),
                accountID: draft.accountID,
                categoryID: draft.categoryID
            )
        )
    }
}
