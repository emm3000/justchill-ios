extension String {
    var withoutSolesSymbol: String {
        let text = withoutOuterSpaces
        guard text.lowercased().hasPrefix("s/") else { return text }
        return String(text.dropFirst(2)).withoutOuterSpaces
    }
}
