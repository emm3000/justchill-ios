extension Movement {
    private static let namelessSplit = "Gasto compartido"

    /// What a Split calls this Spend, on its page and in the note of each Loan.
    /// `categoryName` is nil when it has no live Category.
    public func splitName(categoryName: String?) -> String {
        let note = description.withoutOuterSpaces
        return note.isEmpty ? categoryName ?? Self.namelessSplit : note
    }
}
