/// Somebody who took part in a Spend, besides the user.
public struct SplitPerson: Hashable, Sendable {
    public let person: Person
    /// Nil while their Share is an equal one.
    public let changedShare: Amount?

    public init(person: Person, changedShare: Amount? = nil) {
        self.person = person
        self.changedShare = changedShare
    }
}
