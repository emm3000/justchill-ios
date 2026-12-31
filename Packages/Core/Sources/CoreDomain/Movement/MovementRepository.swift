public protocol MovementRepository: Sendable {
    /// Adding an id that is already stored writes nothing, so a repeated save makes one Movement.
    func add(_ movement: Movement) async throws(DomainError)
    func movements(in month: Month) -> any AsyncSequence<[Movement], DomainError>
}
