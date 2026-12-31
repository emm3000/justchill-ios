public struct LedgerVersion: Hashable, Sendable {
    private let rawValue: Int64

    public init(_ rawValue: Int64) {
        self.rawValue = rawValue
    }
}
