public struct Person: Hashable, Sendable {
    public let name: String
    public let key: PersonKey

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

    var isUser: Bool {
        key == .user
    }
}

extension [Person] {
    public func matching(_ text: String) -> [Person] {
        let typed = PersonKey(text).rawValue
        guard !typed.isEmpty else { return self }
        return filter { PersonKey($0.name).rawValue.contains(typed) }
    }
}
