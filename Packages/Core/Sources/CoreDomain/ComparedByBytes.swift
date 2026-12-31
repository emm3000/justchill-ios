/// A text that is equal to another only when both have the same bytes, as SQLite compares them.
/// Swift takes `ñ` and `n` followed by U+0303 for the same text, and would join two rows that are stored apart.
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

    /// Two equal texts have the same bytes, so Swift's own hash serves.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(wrappedValue)
    }
}
