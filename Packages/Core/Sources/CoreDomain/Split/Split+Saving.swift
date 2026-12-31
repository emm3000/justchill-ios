extension Split {
    /// What a save writes: `people` over the Spend as it is stored at that moment.
    /// Refuses with `changedSinceShown` when that is not `shown`, before any other refusal.
    /// A Person already known in `ledger` keeps the name they are shown with.
    public init(
        saving people: [SplitPerson], of shown: Movement, over stored: Movement, knownIn ledger: LoanLedger,
        today: Day
    ) throws(DomainError) {
        guard stored == shown else { throw DomainError.changedSinceShown }
        let named = people.map { split in
            SplitPerson(person: ledger.person(split.person.key) ?? split.person, changedShare: split.changedShare)
        }
        try self.init(of: stored, among: named)
        guard Day(stored.occurredAt) <= today else { throw DomainError.occurredAfterToday }
    }
}
