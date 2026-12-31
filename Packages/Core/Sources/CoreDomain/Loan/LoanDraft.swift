/// What the pad of a new debt has collected when a tap on a Person saves it.
public struct LoanDraft: Hashable, Sendable {
    public let id: LoanID
    public let direction: LoanDirection
    public let person: Person
    public let principal: Amount
    public let interest: Interest
    public let note: Note
    public let moment: LoanMoment

    public init(
        id: LoanID,
        direction: LoanDirection,
        person: Person,
        principal: Amount,
        interest: Interest,
        note: Note,
        moment: LoanMoment
    ) {
        self.id = id
        self.direction = direction
        self.person = person
        self.principal = principal
        self.interest = interest
        self.note = note
        self.moment = moment
    }
}
