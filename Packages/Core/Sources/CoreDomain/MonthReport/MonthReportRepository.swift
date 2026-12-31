public protocol MonthReportRepository: Sendable {
    func ledger(for month: Month) -> any AsyncSequence<MonthReportLedger, DomainError>
}
