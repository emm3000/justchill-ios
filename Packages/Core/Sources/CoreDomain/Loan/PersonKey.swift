/// What makes two spellings of a name one Person. It is stored and travels in the file, so Android makes the same one.
public struct PersonKey: Hashable, Comparable, Sendable {
    /// "Tú", the person who uses the app.
    static let user = PersonKey(stored: "tu")

    private static let combiningMarks: ClosedRange<Unicode.Scalar> = "\u{0300}"..."\u{036F}"
    private static let unmarked: [Unicode.Scalar: Unicode.Scalar] = [
        "á": "a", "à": "a", "â": "a", "ä": "a", "ã": "a",
        "é": "e", "è": "e", "ê": "e", "ë": "e",
        "í": "i", "ì": "i", "î": "i", "ï": "i",
        "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o",
        "ú": "u", "ù": "u", "û": "u", "ü": "u",
        "ñ": "n", "ç": "c",
    ]

    public let rawValue: String

    public init(_ name: String) {
        var folded = String.UnicodeScalarView()
        for scalar in name.lowercased().unicodeScalars where !Self.combiningMarks.contains(scalar) {
            folded.append(Self.unmarked[scalar] ?? scalar)
        }
        rawValue = String(folded).withSingleSpaces
    }

    /// The key of a stored row, as it was.
    public init(stored: String) {
        rawValue = stored
    }

    public static func < (lhs: PersonKey, rhs: PersonKey) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
