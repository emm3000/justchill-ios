import Foundation

extension Loan {
    /// The Loan as it would be stored.
    public func applying(_ changes: LoanChanges, now: Date, in timeZone: TimeZone) throws(DomainError) -> Loan {
        let person = changes.person ?? person
        let principal = changes.principal ?? principal
        guard principal != .zero else { throw DomainError.zeroAmount }
        // A copy from Android can bring a Loan with "Tú", which keeps its name through any other change.
        guard !person.isUser || person == self.person else { throw DomainError.personIsUser }
        return Loan(
            id: id,
            direction: direction,
            person: person,
            principal: principal,
            interest: changes.interest ?? interest,
            totalDue: try totalDue(applying: changes),
            note: changes.note?.text ?? note,
            lentAt: try LoanMoment(day: changes.day, kept: lentAt).occurredAt(now: now, in: timeZone)
        )
    }

    /// Worked out again only with another Principal or Interest, because a copy can bring one that does not match them.
    func totalDue(applying changes: LoanChanges) throws(DomainError) -> Amount {
        let principal = changes.principal ?? principal
        let interest = changes.interest ?? interest
        guard principal != self.principal || interest != self.interest else { return totalDue }
        return try interest.totalDue(on: principal)
    }
}
