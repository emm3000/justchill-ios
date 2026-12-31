extension Character {
    /// From 0 to 9, and not the digits of other scripts.
    var isPlainDigit: Bool {
        ("0"..."9").contains(self)
    }
}
