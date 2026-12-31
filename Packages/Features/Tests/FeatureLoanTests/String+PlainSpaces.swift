extension String {
    var withPlainSpaces: String {
        replacing("\u{00A0}", with: " ")
    }
}
