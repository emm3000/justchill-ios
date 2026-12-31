extension Movement {
    private static let namelessSplit = "Gasto compartido"

    public func splitName(liveCategoryName: String?) -> String {
        let note = description.withoutOuterSpaces
        return note.isEmpty ? liveCategoryName ?? Self.namelessSplit : note
    }
}
