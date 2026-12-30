import Foundation

public struct CreateMovementUseCase: Sendable {
    private let movements: any MovementRepository
    private let clock: any WallClock
    private let zone: TimeZone

    public init(movements: any MovementRepository, clock: any WallClock, zone: TimeZone) {
        self.movements = movements
        self.clock = clock
        self.zone = zone
    }

    public func callAsFunction(_ insert: MovementInsert) async throws(DomainError) -> MovementID {
        guard insert.amount != Amount.zero else { throw DomainError.zeroAmount }
        let today: OccurredAt = OccurredAt(clock.now, in: zone)
        guard !insert.occurredAt.isOnLaterDay(than: today) else { throw DomainError.occurredAfterToday }
        let movement: Movement = Movement(id: MovementID(UUID().uuidString), insert)
        try await movements.create(movement)
        return movement.id
    }
}
