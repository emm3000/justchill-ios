/// The days of the first and the last Movement of the whole ledger.
public struct LedgerSpan: Hashable, Sendable {
    public let first: Day
    public let last: Day

    public init(first: Day, last: Day) {
        self.first = first
        self.last = last
    }
}
