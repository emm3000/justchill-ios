extension Account {
    private static let longestTypedName = 30

    /// Whether the field takes `typed`. A longer name, which only a copy brings, can shrink and not grow.
    public static func nameFits(_ typed: String, replacing current: String) -> Bool {
        typed.count <= longestTypedName || typed.count <= current.count
    }

    public func isChanged(name typedName: String, type typedType: AccountType) -> Bool {
        typedName.withoutOuterSpaces != name.withoutOuterSpaces || typedType != type
    }
}

extension [Account] {
    /// The name as it is stored for the Account `id`, or for a new one. These are the live Accounts.
    public func name(_ typed: String, for id: AccountID?) throws(DomainError) -> String {
        let name = typed.withoutOuterSpaces
        guard !name.isEmpty else { throw DomainError.blankName }
        if let own = first(where: { $0.id == id }), name.isSameName(as: own.name) { return name }
        guard !contains(where: { $0.id != id && $0.name.isSameName(as: name) }) else {
            throw DomainError.accountNameTaken
        }
        return name
    }
}
