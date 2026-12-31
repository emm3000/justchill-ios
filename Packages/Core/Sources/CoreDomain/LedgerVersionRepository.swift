public protocol LedgerVersionRepository: Sendable {
    var versions: any AsyncSequence<LedgerVersion, DomainError> { get }
}
