import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreDatabase

/// "Deshacer" after a save and after a delete. `docs/product/undo.md`, "What is stored".
@Suite(.timeLimit(.minutes(1)))
struct GRDBMovementUndoTests {
    private let lunch: Movement
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let tables: LedgerTables
    private let clock: MovableClock
    private let repository: GRDBMovementRepository

    init() async throws {
        lunch = try Self.makeLunch()
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
        clock = try MovableClock("2026-12-28T18:45:10Z")
        repository = GRDBMovementRepository(database: database, clock: clock)
        try await repository.add(lunch)
        try clock.move(to: "2026-12-28T18:45:16Z")
    }

    @Test("undoing a save deletes the Movement, with one time")
    func undoesASave() async throws {
        try await repository.undoAdding(lunch)

        let undoneAt = clock.now.epochMilliseconds
        #expect(
            try await tables.row("createdAt, updatedAt, deletedAt", of: "A", in: "transactions")
                == [undoneAt - 6_000, undoneAt, undoneAt])
    }

    @Test("after undoing a save, the pad saves again under its new id and leaves one live Movement")
    func savesAgain() async throws {
        try await repository.undoAdding(lunch)

        let again = try Self.makeLunch(id: "B")
        try await repository.add(again)
        try await repository.add(again)

        #expect(try await liveIDs() == ["B"])
    }

    @Test("the id of a save that was undone saves nothing more")
    func refusesTheOldID() async throws {
        try await repository.undoAdding(lunch)

        await #expect(throws: DomainError.alreadyNoted) { try await repository.add(lunch) }
        #expect(try await liveIDs() == [])
    }

    @Test("undoing a save that replaced an earlier one leaves no Movement")
    func undoesAReplacement() async throws {
        let corrected = try Self.makeLunch(cents: 2_000)
        try await repository.add(corrected)

        try await repository.undoAdding(corrected)

        #expect(try await liveIDs() == [])
    }

    @Test(
        "a save is not undone once its Movement, its Account or its Category is not as it left them",
        arguments: [
            "UPDATE transactions SET amount = 1900 WHERE transactionId = 'A'",
            // Changed, and put back by hand.
            "UPDATE transactions SET updatedAt = updatedAt + 1 WHERE transactionId = 'A'",
            "UPDATE transactions SET deletedAt = updatedAt WHERE transactionId = 'A'",
            "UPDATE accounts SET deletedAt = 1",
            "UPDATE categories SET deletedAt = 1",
        ])
    func refusesASave(change: String) async throws {
        try await tables.execute(change)
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoAdding(lunch) }
        #expect(try await tables.everything() == before)
    }

    @Test("a save without Category is undone too")
    func undoesWithoutCategory() async throws {
        let taxi = try Self.makeLunch(id: "taxi", categoryID: nil)
        try await repository.add(taxi)

        try await repository.undoAdding(taxi)

        #expect(try await liveIDs() == ["A"])
    }

    @Test("a save is undone only once")
    func undoesASaveOnce() async throws {
        try await repository.undoAdding(lunch)
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoAdding(lunch) }
        #expect(try await tables.everything() == before)
    }

    @Test("undoing a delete brings the same row back, and only its updatedAt is new")
    func undoesADelete() async throws {
        let columns = "type, amount, description, occurredAt, categoryId, accountId, createdAt, deletedAt"
        let before = try await tables.row(columns, of: "A", in: "transactions")
        let deleted = try await repository.delete(lunch.id)
        try clock.move(to: "2026-12-28T18:45:21Z")

        try await repository.undoDeleting(deleted)

        #expect(deleted.movement == lunch)
        #expect(try await tables.row(columns, of: "A", in: "transactions") == before)
        #expect(
            try await tables.row("updatedAt", of: "A", in: "transactions") == [clock.now.epochMilliseconds])
    }

    @Test("a Movement whose Category was already deleted comes back")
    func undoesWithoutLiveCategory() async throws {
        try await tables.execute("UPDATE categories SET deletedAt = 1, updatedAt = updatedAt + 1")
        let deleted = try await repository.delete(lunch.id)

        try await repository.undoDeleting(deleted)

        #expect(try await liveIDs() == ["A"])
    }

    @Test(
        "a write to any table of the ledger after a delete refuses its undo",
        arguments: [
            "UPDATE accounts SET updatedAt = updatedAt + 1",
            "UPDATE categories SET updatedAt = updatedAt + 1",
            """
            INSERT INTO loans (loanId, direction, personName, personKey, principal, totalDue, lentAt, createdAt, updatedAt)
            VALUES ('loan', 'Lent', 'Ana', 'ana', 100, 100, '2026-12-28T13:00:00', 1, 1)
            """,
            "INSERT INTO monthly_limits (month, amount, createdAt, updatedAt) VALUES ('2026-12', 100, 1, 1)",
        ])
    func refusesADelete(write: String) async throws {
        let deleted = try await repository.delete(lunch.id)
        try await tables.execute(write)
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deleted) }
        #expect(try await tables.everything() == before)
    }

    @Test("a write made with the clock moved back refuses it too")
    func refusesAfterTheClockMovesBack() async throws {
        let deleted = try await repository.delete(lunch.id)
        try clock.move(to: "2026-12-01T12:00:00Z")
        try await repository.add(try Self.makeLunch(id: "B"))

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deleted) }
        #expect(try await liveIDs() == ["B"])
    }

    @Test("a delete is undone only once")
    func undoesADeleteOnce() async throws {
        let deleted = try await repository.delete(lunch.id)
        try await repository.undoDeleting(deleted)
        try clock.move(to: "2026-12-28T18:45:30Z")
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deleted) }
        #expect(try await tables.everything() == before)
    }

    @Test("a row that is not deleted any more is not brought back, though the times add up to the same")
    func refusesALiveRow() async throws {
        let deleted = try await repository.delete(lunch.id)
        try await tables.execute("UPDATE transactions SET deletedAt = NULL, amount = 1900")
        let before = try await tables.everything()

        await #expect(throws: DomainError.changedSinceShown) { try await repository.undoDeleting(deleted) }
        #expect(try await tables.everything() == before)
    }

    @Test("two undos of the same save at once: one works, and no Movement is left")
    func undoesASaveTwiceAtOnce() async throws {
        async let first = succeeds { try await repository.undoAdding(lunch) }
        async let second = succeeds { try await repository.undoAdding(lunch) }

        #expect(await [first, second].count { $0 } == 1)
        #expect(try await liveIDs() == [])
    }

    @Test("undoing a save while its pad saves another Amount: only one of them works, and never two Movements are left")
    func undoesBesideAnotherWrite() async throws {
        let corrected = try Self.makeLunch(cents: 2_000)

        async let isUndone = succeeds { try await repository.undoAdding(lunch) }
        async let isReplaced = succeeds { try await repository.add(corrected) }

        let (undone, replaced) = await (isUndone, isReplaced)
        #expect(undone != replaced)
        #expect(try await liveIDs() == (undone ? [] : ["A"]))
    }

    private func succeeds(_ write: () async throws -> Void) async -> Bool {
        do {
            try await write()
            return true
        } catch {
            return false
        }
    }

    private func liveIDs() async throws -> Set<String> {
        try await tables.ids(in: "transactions", where: "deletedAt IS NULL")
    }

    /// S/ 18.00, "Almuerzo", saved on 28 December 2026 at 13:45:10.
    private static func makeLunch(
        id: String = "A", cents: Int64 = 1_800, categoryID: CategoryID? = .seededGroceries
    ) throws -> Movement {
        Movement(
            id: MovementID(id), type: .spend, amount: try Amount(cents: cents), description: "Almuerzo",
            occurredAt: try OccurredAt(year: 2026, month: 12, day: 28, hour: 13, minute: 45, second: 10),
            accountID: .seededCash, categoryID: categoryID)
    }
}
