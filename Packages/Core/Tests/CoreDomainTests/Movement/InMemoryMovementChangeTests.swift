import CoreDomain
import CoreTesting
import Testing

/// The fake answers as the database does, so the tests of a model can trust it.
@Suite(.timeLimit(.minutes(1)))
struct InMemoryMovementChangeTests {
    private let today: Day
    private let lunch: Movement
    private let movements: InMemoryMovementRepository

    init() throws {
        today = try Day(year: 2026, month: 12, day: 28)
        lunch = Movement(
            id: MovementID("lunch"),
            type: .spend,
            amount: try Amount(cents: 1_800),
            description: "Almuerzo",
            occurredAt: try OccurredAt(year: 2026, month: 12, day: 27, hour: 13, minute: 45, second: 10),
            accountID: AccountID("cash"),
            categoryID: nil
        )
        movements = InMemoryMovementRepository(movements: [lunch])
    }

    @Test("whoever reads a Movement gets each change, and then its delete")
    func followsMovement() async throws {
        var change = MovementChange()
        change.note = Note("Cena")
        var reads = movements.movement(lunch.id).makeAsyncIterator()
        try #require(try await reads.next(isolation: #isolation) == lunch)

        try await movements.save(change, to: lunch.id, today: today)
        try #require(try await reads.next(isolation: #isolation) == lunch.changed(by: change))
        _ = try await movements.delete(lunch.id)

        #expect(try await reads.next(isolation: #isolation) == .some(nil))
    }

    @Test("a deleted Movement takes no second delete, and its pad does not bring it back")
    func refusesDeleted() async throws {
        _ = try await movements.delete(lunch.id)

        await #expect(throws: DomainError.movementNotFound) {
            _ = try await movements.delete(lunch.id)
        }
        await #expect(throws: DomainError.alreadyNoted) {
            try await movements.add(lunch)
        }
    }
}
