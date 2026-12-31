/// What a person changed on the page of a debt. Nil is a value left as it is stored.
public struct LoanChanges: Hashable, Sendable {
    public let person: Person?
    public let principal: Amount?
    public let interest: Interest?
    public let note: Note?
    public let day: Day?

    public init(
        person: Person? = nil,
        principal: Amount? = nil,
        interest: Interest? = nil,
        note: Note? = nil,
        day: Day? = nil
    ) {
        self.person = person
        self.principal = principal
        self.interest = interest
        self.note = note
        self.day = day
    }
}
