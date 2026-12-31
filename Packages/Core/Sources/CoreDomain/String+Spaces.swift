extension String {
    /// With no space at the ends. A space is every code point with the Unicode property White_Space.
    public var withoutOuterSpaces: String {
        let isSpace = { (scalar: Unicode.Scalar) in scalar.properties.isWhitespace }
        let start = unicodeScalars.drop(while: isSpace)
        return String(String.UnicodeScalarView(start.reversed().drop(while: isSpace).reversed()))
    }

    /// On one line: each run of spaces, line breaks included, is one space, and there is none at the ends.
    var withSingleSpaces: String {
        unicodeScalars
            .split { $0.properties.isWhitespace }
            .map { String($0) }
            .joined(separator: " ")
    }
}
