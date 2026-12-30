import CoreDomain
import CoreTesting
import Foundation
import Testing

struct CreateMovementUseCaseTests {
    private let lima: TimeZone
    private let lateAugustNightInLima: FixedClock
    private let cashAccountID: AccountID = AccountID("cash")

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        lateAugustNightInLima = try FixedClock("2026-09-01T04:30:00Z")
    }

    @Test("records the movement and returns the id it was stored under")
    func recordsAndReturnsID() async throws {
        let repository: InMemoryMovementRepository = InMemoryMovementRepository()
        let createMovement: CreateMovementUseCase = makeUseCase(repository)
        let lunch: MovementInsert = try makeInsert(
            cents: 1_250, occurredAt: OccurredAt(year: 2026, month: 8, day: 31, hour: 13, minute: 0, second: 0))

        let createdID: MovementID = try await createMovement(lunch)

        let stored: Movement = try #require(repository.stored.first)
        #expect(repository.stored.count == 1)
        #expect(stored.id == createdID)
        #expect(stored.amount == lunch.amount)
        #expect(stored.type == .spend)
        #expect(stored.accountID == cashAccountID)
        #expect(stored.occurredAt == lunch.occurredAt)
    }

    @Test("gives every recorded movement its own id")
    func distinctIDs() async throws {
        let repository: InMemoryMovementRepository = InMemoryMovementRepository()
        let createMovement: CreateMovementUseCase = makeUseCase(repository)
        let taxi: MovementInsert = try makeInsert(
            cents: 899, occurredAt: OccurredAt(year: 2026, month: 8, day: 31, hour: 9, minute: 0, second: 0))

        let firstID: MovementID = try await createMovement(taxi)
        let secondID: MovementID = try await createMovement(taxi)

        #expect(firstID != secondID)
    }

    @Test("refuses a zero Amount and records nothing")
    func refusesZeroAmount() async throws {
        let repository: InMemoryMovementRepository = InMemoryMovementRepository()
        let createMovement: CreateMovementUseCase = makeUseCase(repository)
        let nothing: MovementInsert = try makeInsert(
            cents: 0, occurredAt: OccurredAt(year: 2026, month: 8, day: 31, hour: 9, minute: 0, second: 0))

        await #expect(throws: DomainError.zeroAmount) {
            try await createMovement(nothing)
        }
        #expect(repository.stored.isEmpty)
    }

    @Test("refuses a movement dated after today in the injected zone, though UTC is already there")
    func refusesTomorrowInZone() async throws {
        let repository: InMemoryMovementRepository = InMemoryMovementRepository()
        let createMovement: CreateMovementUseCase = makeUseCase(repository)
        let tomorrowInLima: MovementInsert = try makeInsert(
            cents: 500, occurredAt: OccurredAt(year: 2026, month: 9, day: 1, hour: 0, minute: 10, second: 0))

        await #expect(throws: DomainError.occurredAfterToday) {
            try await createMovement(tomorrowInLima)
        }
        #expect(repository.stored.isEmpty)
    }

    @Test("accepts a later hour of today, since only the date is checked")
    func acceptsLaterToday() async throws {
        let repository: InMemoryMovementRepository = InMemoryMovementRepository()
        let createMovement: CreateMovementUseCase = makeUseCase(repository)
        let lastMinuteToday: MovementInsert = try makeInsert(
            cents: 500, occurredAt: OccurredAt(year: 2026, month: 8, day: 31, hour: 23, minute: 59, second: 0))

        _ = try await createMovement(lastMinuteToday)

        #expect(repository.stored.count == 1)
    }

    private func makeUseCase(_ repository: InMemoryMovementRepository) -> CreateMovementUseCase {
        CreateMovementUseCase(movements: repository, clock: lateAugustNightInLima, zone: lima)
    }

    private func makeInsert(cents: Int64, occurredAt: OccurredAt) throws -> MovementInsert {
        MovementInsert(
            type: .spend,
            amount: try Amount(cents: cents),
            description: "",
            occurredAt: occurredAt,
            accountID: cashAccountID,
            categoryID: nil
        )
    }
}
