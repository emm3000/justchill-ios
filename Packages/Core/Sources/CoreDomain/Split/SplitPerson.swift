public struct SplitPerson: Hashable, Sendable {
    public let person: Person
    public let changedShare: Amount?

    public init(person: Person, changedShare: Amount? = nil) {
        self.person = person
        self.changedShare = changedShare
    }
}
