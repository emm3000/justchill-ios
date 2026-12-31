extension Movement {
    /// This Movement with `change` over it. The hour stays, also when the day changes.
    public func changed(by change: MovementChange) -> Movement {
        let day = change.day ?? Day(occurredAt)
        return Movement(
            id: id,
            type: change.filing?.type ?? type,
            amount: change.amount ?? amount,
            description: change.note?.text ?? description,
            occurredAt: OccurredAt(
                month: day.month, day: day.number, hour: occurredAt.hour, minute: occurredAt.minute,
                second: occurredAt.second),
            accountID: change.accountID ?? accountID,
            categoryID: change.filing.map(\.categoryID) ?? categoryID
        )
    }

    /// What a save writes: `change` over the Movement as it is stored at that moment.
    public init(saving change: MovementChange, over stored: Movement, today: Day) throws(DomainError) {
        guard change.amount != .zero else { throw DomainError.zeroAmount }
        let changed = stored.changed(by: change)
        guard Day(changed.occurredAt) <= today else { throw DomainError.occurredAfterToday }
        self = changed
    }
}
