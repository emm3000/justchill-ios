import CoreDomain
import CoreTesting
import Testing

/// The fake undoes and refuses as the database does.
struct InMemoryMovementUndoTests {
    private let lunch: Movement
    private let movements = InMemoryMovementRepository()

    init() throws {
        lunch = Movement(
            id: MovementID("lunch"), type: .spend, amount: try Amount(cents: 1_800), description: "Almuerzo",
            occurredAt: try OccurredAt(year: 2026, month: 12, day: 28, hour: 13, minute: 45, second: 10),
            accountID: AccountID("yape"), categoryID: CategoryID("food"))
    }

    @Test("undoing a save takes it away, and its id saves nothing more")
    func undoesASave() async throws {
        try await movements.add(lunch)

        try await movements.undoAdding(lunch)

        #expect(movements.stored.isEmpty)
        await #expect(throws: DomainError.alreadyNoted) { try await movements.add(lunch) }
    }

    @Test("a save changed since, even if it was put back by hand, is not undone")
    func refusesAChangedSave() async throws {
        try await movements.add(lunch)
        movements.changeElsewhere(lunch)

        await #expect(throws: DomainError.changedSinceShown) { try await movements.undoAdding(lunch) }
        #expect(movements.stored == [lunch])
    }

    @Test("a save whose Category was deleted since is not undone")
    func refusesWithoutCategory() async throws {
        try await movements.add(lunch)
        movements.deleteElsewhere(CategoryID("food"))

        await #expect(throws: DomainError.changedSinceShown) { try await movements.undoAdding(lunch) }
    }

    @Test("a save whose Account was deleted since is not undone")
    func refusesWithoutAccount() async throws {
        try await movements.add(lunch)
        movements.deleteElsewhere(AccountID("yape"))

        await #expect(throws: DomainError.changedSinceShown) { try await movements.undoAdding(lunch) }
    }

    @Test("undoing a delete brings the Movement back, once")
    func undoesADelete() async throws {
        try await movements.add(lunch)
        let deleted = try await movements.delete(lunch.id)

        try await movements.undoDeleting(deleted)

        #expect(movements.stored == [lunch])
        await #expect(throws: DomainError.changedSinceShown) { try await movements.undoDeleting(deleted) }
    }

    @Test("a write after a delete refuses its undo")
    func refusesALateUndo() async throws {
        try await movements.add(lunch)
        let deleted = try await movements.delete(lunch.id)
        movements.deleteElsewhere(CategoryID("food"))

        await #expect(throws: DomainError.changedSinceShown) { try await movements.undoDeleting(deleted) }
        #expect(movements.stored.isEmpty)
    }
}
