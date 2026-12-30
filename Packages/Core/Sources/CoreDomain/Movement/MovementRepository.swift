public protocol MovementRepository: Sendable {
    func create(_ movement: Movement) async throws(DomainError)
    func movements(in month: Month) -> any AsyncSequence<[Movement], DomainError>
    func categorizedMovements(from start: OccurredAt) -> any AsyncSequence<[Movement], DomainError>
}
