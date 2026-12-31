public protocol LedgerVersionRepository: Sendable {
    /// The version now, and then the one after each write to the ledger, wherever it comes from.
    var versions: any AsyncSequence<LedgerVersion, DomainError> { get }
}
