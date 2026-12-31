// Swift takes `ñ` and `n` followed by U+0303 for the same text, and SQLite does not: compared as Swift does,
// two rows that are stored apart would be joined.
@propertyWrapper
public struct ComparedByBytes: Hashable, Comparable, Sendable {
    public var wrappedValue: String

    public init(wrappedValue: String) {
        self.wrappedValue = wrappedValue
    }

    public static func == (lhs: ComparedByBytes, rhs: ComparedByBytes) -> Bool {
        lhs.wrappedValue.utf8.elementsEqual(rhs.wrappedValue.utf8)
    }

    public static func < (lhs: ComparedByBytes, rhs: ComparedByBytes) -> Bool {
        lhs.wrappedValue.utf8.lexicographicallyPrecedes(rhs.wrappedValue.utf8)
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(wrappedValue)
    }
}
