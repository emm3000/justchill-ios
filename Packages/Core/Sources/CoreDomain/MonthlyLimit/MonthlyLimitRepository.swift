public protocol MonthlyLimitRepository: Sendable {
    /// Nil when the Month has no limit.
    func limit(for month: Month) -> any AsyncSequence<Amount?, DomainError>
    /// Holds from the current Month on, and drops what was written for later Months.
    func set(_ limit: MonthlyLimit) async throws(DomainError)
    /// Leaves the current Month and the ones after with no limit. Closed Months keep theirs.
    func removeLimit() async throws(DomainError)
}
