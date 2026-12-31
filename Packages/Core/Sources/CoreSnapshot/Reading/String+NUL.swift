/// The database keeps a text only up to its first NUL, so none can go past the reader.
/// `docs/product/copy-file.md`, "A NUL in a text".
extension String {
    private static let nul: Unicode.Scalar = "\0"

    var hasNUL: Bool {
        unicodeScalars.contains(Self.nul)
    }

    var withoutNUL: String {
        guard hasNUL else { return self }
        return String(String.UnicodeScalarView(unicodeScalars.filter { $0 != Self.nul }))
    }
}
