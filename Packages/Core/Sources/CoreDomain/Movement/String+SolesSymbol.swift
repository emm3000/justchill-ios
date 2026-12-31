extension String {
    /// Without the spaces at the ends, and without an `S/` or `s/` at the start with the spaces after it.
    var withoutSolesSymbol: String {
        let text = withoutOuterSpaces
        guard text.lowercased().hasPrefix("s/") else { return text }
        return String(text.dropFirst(2)).withoutOuterSpaces
    }
}
