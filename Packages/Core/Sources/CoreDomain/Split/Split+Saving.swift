extension Split {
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
