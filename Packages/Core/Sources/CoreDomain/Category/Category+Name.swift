extension [Category] {
    static let reservedName = "Sin categoría"

    public func name(_ typed: String, for id: CategoryID?, type: CategoryType) throws(DomainError) -> String {
        let name = typed.withoutOuterSpaces
        guard !name.isEmpty else { throw DomainError.blankName }
        if let own = first(where: { $0.id == id }), name.isSameName(as: own.name) { return name }
        guard !name.isSameName(as: Self.reservedName) else { throw DomainError.reservedCategoryName }
        guard !contains(where: { $0.id != id && $0.type == type && $0.name.isSameName(as: name) }) else {
            throw DomainError.categoryNameTaken
        }
        return name
    }

    public func name(fromSearch word: String, type: CategoryType) -> String? {
        let word = word.withoutOuterSpaces
        // The page that opens with it checks the same text again, so what is checked here has its capital already.
        return try? name(word.prefix(1).uppercased() + word.dropFirst(), for: nil, type: type)
    }
}
