public protocol MonthlyLimitRepository: Sendable {
    func limit(for month: Month) -> any AsyncSequence<Amount?, DomainError>
    func set(_ limit: MonthlyLimit) async throws(DomainError)
    func removeLimit() async throws(DomainError)
}
