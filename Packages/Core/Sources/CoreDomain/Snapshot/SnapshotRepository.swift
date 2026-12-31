/// The whole ledger at once: what an Export saves, and what a Restore replaces.
public protocol SnapshotRepository: Sendable {
    /// Every live row, all of them from the same moment.
    func ledger() async throws(DomainError) -> Ledger

    /// Replaces everything on the phone with `ledger`, or changes nothing. Once it begins to write it finishes, even
    /// if the task that asked is cancelled. Refuses with `changedSinceShown` when the live ledger is not `shown`.
    func restore(_ ledger: Ledger, replacing shown: Ledger) async throws(DomainError) -> LedgerCounts
}
