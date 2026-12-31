extension String {
    /// The space after "S/" does not break. A plain one is easier to read in a test.
    var withPlainSpaces: String {
        replacing("\u{00A0}", with: " ")
    }
}
