public struct MovementID: Hashable, Comparable, Sendable {
    @ComparedByBytes public private(set) var rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public static func < (lhs: MovementID, rhs: MovementID) -> Bool {
        lhs._rawValue < rhs._rawValue
    }
}
