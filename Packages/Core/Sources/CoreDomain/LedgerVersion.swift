/// Tells whether anything in the ledger was written since a delete. `docs/product/undo.md`, "What is stored".
public struct LedgerVersion: Hashable, Sendable {
    private let rawValue: Int64

    public init(_ rawValue: Int64) {
        self.rawValue = rawValue
    }
}
