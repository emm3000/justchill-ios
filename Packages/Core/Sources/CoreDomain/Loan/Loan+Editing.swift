import Foundation

extension Loan {
    /// The Loan as it would be stored. The Total due is worked out again only with another Principal or Interest.
    public func applying(_ changes: LoanChanges, now: Date, in timeZone: TimeZone) throws(DomainError) -> Loan {
        let person = changes.person ?? person
        let principal = changes.principal ?? principal
        let interest = changes.interest ?? interest
        guard principal != .zero else { throw DomainError.zeroAmount }
        // A copy from Android can bring a Loan with "Tú", which keeps its name through any other change.
        guard !person.isUser || person == self.person else { throw DomainError.personIsUser }
        let isDueAgain = principal != self.principal || interest != self.interest
        return Loan(
            id: id,
            direction: direction,
            person: person,
            principal: principal,
            interest: interest,
            totalDue: isDueAgain ? try interest.totalDue(on: principal) : totalDue,
            note: changes.note?.text ?? note,
            lentAt: try LoanMoment(day: changes.day, kept: lentAt).occurredAt(now: now, in: timeZone)
        )
    }
}
