import Foundation

/// Money lent to a Person or borrowed from one. It never touches a Movement (ADR 010).
public struct Loan: Hashable, Sendable {
    public let id: LoanID
    public let direction: LoanDirection
    public let person: Person
    public let principal: Amount
    public let interest: Interest
    /// Stored, and not always Principal plus Interest: a copy can bring another.
    public let totalDue: Amount
    public let note: String
    public let lentAt: OccurredAt

    /// A stored Loan, as it was. What a person asks to save now uses `init(recording:now:in:)`.
    public init(
        id: LoanID,
        direction: LoanDirection,
        person: Person,
        principal: Amount,
        interest: Interest,
        totalDue: Amount,
        note: String,
        lentAt: OccurredAt
    ) {
        self.id = id
        self.direction = direction
        self.person = person
        self.principal = principal
        self.interest = interest
        self.totalDue = totalDue
        self.note = note
        self.lentAt = lentAt
    }
}

extension Loan {
    public init(recording draft: LoanDraft, now: Date, in timeZone: TimeZone) throws(DomainError) {
        guard draft.principal != .zero else { throw DomainError.zeroAmount }
        guard !draft.person.isUser else { throw DomainError.personIsUser }
        self.init(
            id: draft.id,
            direction: draft.direction,
            person: draft.person,
            principal: draft.principal,
            interest: draft.interest,
            totalDue: try draft.interest.totalDue(on: draft.principal),
            note: draft.note.text,
            lentAt: try draft.moment.occurredAt(now: now, in: timeZone)
        )
    }
}
