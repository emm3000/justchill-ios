/// The other side of a Loan. The key says who it is, the name only how it is written.
public struct Person: Hashable, Sendable {
    public let name: String
    public let key: PersonKey

    /// A stored Person, as it was. A name that somebody types uses `init(typed:)`.
    public init(name: String, key: PersonKey) {
        self.name = name
        self.key = key
    }

    public init(typed: String) throws(DomainError) {
        let name = typed.withoutOuterSpaces
        guard !name.isEmpty else { throw DomainError.blankPersonName }
        let key = PersonKey(name)
        guard key != .user else { throw DomainError.personIsUser }
        self.init(name: name, key: key)
    }

    /// Only a copy from Android can bring one.
    var isUser: Bool {
        key == .user
    }
}

extension [Person] {
    /// Those whose name holds `text`, whatever its case, accents and spaces. Everybody with nothing typed.
    public func matching(_ text: String) -> [Person] {
        let typed = PersonKey(text).rawValue
        guard !typed.isEmpty else { return self }
        return filter { PersonKey($0.name).rawValue.contains(typed) }
    }
}
