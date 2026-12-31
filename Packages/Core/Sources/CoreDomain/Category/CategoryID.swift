public struct CategoryID: Hashable, Sendable {
    @ComparedByBytes public private(set) var rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }
}
