import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureTransaction

/// The app closed after a save was written and before its pad was forgotten, so the pad comes back.
/// `docs/product/amount-pad.md`, "A repeated save".
@Suite(.timeLimit(.minutes(1)))
struct AmountPadRepeatedSaveTests {
    private let fixture: AmountPadFixture
    private let movements = InMemoryMovementRepository()

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("a tap on another Category moves the Movement there, at the hour of that tap")
    func replacesInAnotherCategory() async throws {
        let first = try await saveInFoodAndCloseTheApp()
        let model = fixture.makeModel(movements: movements, clock: try FixedClock("2026-12-15T17:05:00Z"))
        let observing = await model.open()
        defer { observing.cancel() }

        let saved = await model.save(in: fixture.transport.id)

        let stored = try #require(movements.stored.first)
        #expect(movements.stored.count == 1)
        #expect(saved == stored)
        #expect(stored.id == first.id)
        #expect(stored.categoryID == fixture.transport.id)
        #expect(
            try stored.occurredAt == OccurredAt(year: 2026, month: 12, day: 15, hour: 12, minute: 5, second: 0))
    }

    @Test("an Amount corrected before the second tap still replaces the first save")
    func replacesWithAnotherAmount() async throws {
        try await saveInFoodAndCloseTheApp()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.clear()
        model.type(.two, .zero)

        _ = await model.save(in: fixture.transport.id)

        #expect(try movements.stored.map(\.amount) == [Amount(cents: 2_000)])
    }

    @Test("a Movement deleted since stays deleted, and the pad says it was already noted")
    func saysDeletedWasNoted() async throws {
        movements.deleteElsewhere(try await saveInFoodAndCloseTheApp().id)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        let saved = await model.save(in: fixture.food.id)

        #expect(saved == nil)
        #expect(movements.stored.isEmpty)
        #expect(model.prompt == .alreadyNoted)
        #expect(model.acceptsTaps)
    }

    @Test("a Movement changed since stays as it was, and the pad says it was already noted")
    func saysChangedWasNoted() async throws {
        let changed = try await saveInFoodAndChangeItsNote()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        let saved = await model.save(in: fixture.transport.id)

        #expect(saved == nil)
        #expect(movements.stored == [changed])
        #expect(model.prompt == .alreadyNoted)
    }

    @Test("each new tap says it again, also with another type, Account, day and note")
    func saysItAgain() async throws {
        let changed = try await saveInFoodAndChangeItsNote()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        _ = await model.save(in: fixture.transport.id)
        model.change(to: .income)
        model.pick(fixture.bankAccount.id)
        model.pickDay(model.today.previous)
        model.changeNote(to: "Cena")

        let saved = await model.save(in: fixture.salary.id)

        #expect(saved == nil)
        #expect(movements.stored == [changed])
        #expect(model.prompt == .alreadyNoted)
    }

    @Test("a key that leaves the Amount the same leaves the answer too")
    func staysWithTheSameAmount() async throws {
        try await saveInFoodAndChangeItsNote()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        _ = await model.save(in: fixture.transport.id)

        model.enterDecimalPoint()

        #expect(model.typedAmount.shown == "18.")
        #expect(model.prompt == .alreadyNoted)
    }

    @Test("once it was said, another Amount is another Movement")
    func addsAnotherAfterTheAnswer() async throws {
        let changed = try await saveInFoodAndChangeItsNote()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        _ = await model.save(in: fixture.transport.id)

        model.type(.five)
        #expect(model.prompt == .askCategory)
        _ = await model.save(in: fixture.food.id)

        #expect(movements.stored.count == 2)
        #expect(movements.stored.first == changed)
        #expect(try movements.stored.last?.amount == Amount(cents: 18_500))
    }

    @Test("the answer is still there if the system closes the app again")
    func keepsTheAnswer() async throws {
        try await saveInFoodAndChangeItsNote()
        let closedByTheSystem = fixture.makeModel(movements: movements)
        let firstObserving = await closedByTheSystem.open()
        defer { firstObserving.cancel() }
        _ = await closedByTheSystem.save(in: fixture.transport.id)

        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.prompt == .alreadyNoted)
        model.type(.five)
        #expect(await model.save(in: fixture.food.id) != nil)
        #expect(movements.stored.count == 2)
    }

    @Test("a pad closed while its save runs does not come back, whatever the save answers")
    func staysClosed() async throws {
        try await saveInFoodAndChangeItsNote()
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let slowMovements = InMemoryMovementRepository(movements: movements.stored, writeGate: gate)
        let changed = try #require(movements.stored.first)
        slowMovements.changeElsewhere(changed)
        let model = fixture.makeModel(movements: slowMovements)
        let observing = await model.open()
        defer { observing.cancel() }
        let tap = Task { await model.save(in: fixture.transport.id) }
        await model.wait { !$0.acceptsTaps }

        model.close()
        opening.finish()

        #expect(await tap.value == nil)
        #expect(model.prompt == .alreadyNoted)
        #expect(fixture.unsavedStore.isEmpty)
    }

    /// S/ 18.00 in Comida. The Movement is written, and the pad is not forgotten.
    @discardableResult
    private func saveInFoodAndCloseTheApp() async throws -> Movement {
        let closedByTheSystem = fixture.makeModel(movements: movements)
        let observing = await closedByTheSystem.open()
        defer { observing.cancel() }
        closedByTheSystem.type(.one, .eight)
        let unsaved = try #require(fixture.unsavedStore.load())
        let saved = await closedByTheSystem.save(in: fixture.food.id)
        fixture.unsavedStore.keep(unsaved)
        return try #require(saved)
    }

    @discardableResult
    private func saveInFoodAndChangeItsNote() async throws -> Movement {
        let first = try await saveInFoodAndCloseTheApp()
        let changed = Movement(
            id: first.id,
            type: first.type,
            amount: first.amount,
            description: "Cena",
            occurredAt: first.occurredAt,
            accountID: first.accountID,
            categoryID: first.categoryID
        )
        movements.changeElsewhere(changed)
        return changed
    }
}
