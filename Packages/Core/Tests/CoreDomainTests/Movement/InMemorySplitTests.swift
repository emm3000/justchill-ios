import CoreDomain
import CoreTesting
import Testing

/// The fake answers as the database does, so the tests of the page can trust it.
struct InMemorySplitTests {
    private let today: Day
    private let lunch: Movement
    private let movements: InMemoryMovementRepository

    init() throws {
        today = try .fixture("2026-12-28")
        lunch = try SplitFixture.lunch()
        movements = InMemoryMovementRepository(movements: [lunch])
    }

    @Test("a Split leaves the user's Share in the Spend, and keeps the Loans it wrote")
    func splits() async throws {
        let split = try await movements.split(lunch, into: [.fixture("Ana"), .fixture("Beto")], today: today)

        #expect(movements.stored == [split.spend])
        #expect(movements.splitLoans.map(\.principal.cents) == [2_666, 2_666])
        #expect(movements.splitLoans.map(\.note) == ["Almuerzo", "Almuerzo"])
    }

    @Test("the same Split sent twice is written once")
    func splitsOnce() async throws {
        _ = try await movements.split(lunch, into: [.fixture("Ana")], today: today)

        await #expect(throws: DomainError.changedSinceShown) {
            try await movements.split(lunch, into: [.fixture("Ana")], today: today)
        }
        #expect(movements.splitLoans.count == 1)
    }

    @Test("a deleted Spend cannot be split")
    func refusesDeleted() async throws {
        movements.deleteElsewhere(lunch.id)

        await #expect(throws: DomainError.movementNotFound) {
            try await movements.split(lunch, into: [.fixture("Ana")], today: today)
        }
        #expect(movements.splitLoans.isEmpty)
    }
}
