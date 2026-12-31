public protocol MonthReportRepository: Sendable {
    /// Follows every write by itself.
    func ledger(for month: Month) -> any AsyncSequence<MonthReportLedger, DomainError>
}
