public protocol SnapshotRepository: Sendable {
    func ledger() async throws(DomainError) -> Ledger

    func listedMovements() async throws(DomainError) -> [ListedMovement]

    func restore(_ ledger: Ledger, replacing shown: Ledger) async throws(DomainError) -> LedgerCounts
}
