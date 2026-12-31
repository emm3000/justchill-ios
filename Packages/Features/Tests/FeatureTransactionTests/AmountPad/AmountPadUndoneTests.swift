import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureTransaction

/// The pad that "Deshacer" brought back. `docs/product/undo.md`, "The pad that comes back".
@Suite(.timeLimit(.minutes(1)))
struct AmountPadUndoneTests {
    private let fixture: AmountPadFixture
    /// 28 Dec 2026, 13:47:00 in Lima.
    private let clock: MovableClock

    init() throws {
        fixture = try AmountPadFixture()
        clock = try MovableClock("2026-12-28T18:47:00Z")
    }

    @Test("it opens with the type, Amount, Account, day and note that were saved, and asks for the Category")
    func opensWithWhatWasSaved() async throws {
        let undone = try makeLunch()

        let model = fixture.makeModel(undone: undone, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.type == .spend)
        #expect(model.typedAmount.shown == "18")
        #expect(model.account == fixture.bankAccount)
        #expect(try model.day == Day(year: 2026, month: 12, day: 28))
        #expect(model.noteText == "Almuerzo")
        #expect(model.prompt == .askCategoryAgain)
    }

    @Test("the Amount is as it would be typed", arguments: [(1_800, "18"), (320_050, "3,200.50")])
    func showsAmountAsTyped(cents: Int64, shown: String) throws {
        let undone = try makeLunch(cents: cents)

        #expect(fixture.makeModel(undone: undone).typedAmount.shown == shown)
    }

    @Test("it saves another Movement, with a new id and the hour of the first, and two taps make one")
    func savesAgain() async throws {
        let movements = InMemoryMovementRepository()
        let lunch = try makeLunch()
        try await movements.add(lunch)
        try await movements.undoAdding(lunch)
        let model = fixture.makeModel(undone: lunch, movements: movements, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }

        async let first = model.save(in: fixture.food.id)
        async let second = model.save(in: fixture.food.id)

        #expect(await [first, second].compactMap(\.self).count == 1)
        let saved = try #require(movements.stored.first)
        #expect(movements.stored.count == 1)
        #expect(saved.id != lunch.id)
        #expect(saved.occurredAt == lunch.occurredAt)
        #expect(saved.categoryID == fixture.food.id)
    }

    @Test("with another day picked it keeps the hour")
    func keepsHourOnAnotherDay() async throws {
        let undone = try makeLunch()
        let model = fixture.makeModel(undone: undone, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }
        model.pickDay(try Day(year: 2026, month: 12, day: 27))

        let saved = try #require(await model.save(in: fixture.food.id))

        #expect(
            try saved.occurredAt == OccurredAt(year: 2026, month: 12, day: 27, hour: 13, minute: 45, second: 10))
    }

    @Test("saved again after midnight, it stays on its day")
    func staysOnItsDay() async throws {
        let lateNight = try OccurredAt(year: 2026, month: 12, day: 28, hour: 23, minute: 59, second: 58)
        let undone = try makeLunch(at: lateNight)
        try clock.move(to: "2026-12-29T05:00:30Z")
        let model = fixture.makeModel(undone: undone, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }

        let saved = try #require(await model.save(in: fixture.food.id))

        #expect(saved.occurredAt == lateNight)
    }

    @Test("without its Amount it asks for one, and with another it says again that nothing is saved")
    func asksAgainAfterAnotherAmount() throws {
        let undone = try makeLunch()
        let model = fixture.makeModel(undone: undone, clock: clock)

        model.clear()
        #expect(model.prompt == .askAmount)
        model.type(.two, .zero)

        #expect(model.prompt == .askCategoryAgain)
    }

    @Test("a save that failed says so in place of its question")
    func saysSaveFailed() async throws {
        let undone = try makeLunch()
        let model = fixture.makeModel(
            undone: undone, movements: InMemoryMovementRepository(writeFailure: .storageFailure), clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }

        _ = await model.save(in: fixture.food.id)

        #expect(model.prompt == .saveFailed)
    }

    @Test("closed by the system, it comes back with its id, its hour and its question")
    func comesBackAgain() async throws {
        let lunch = try makeLunch()
        let closedByTheSystem = fixture.makeModel(undone: lunch, clock: clock)
        closedByTheSystem.keep()
        let idBefore = try #require(fixture.unsavedStore.load()).movementID
        closedByTheSystem.type(.five)

        let model = fixture.makeModel(clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(model.prompt == .askCategoryAgain)
        let saved = try #require(await model.save(in: fixture.food.id))

        #expect(saved.id == idBefore)
        #expect(saved.occurredAt == lunch.occurredAt)
    }

    @Test("closed by the person, it saves nothing and is forgotten")
    func savesNothingOnClose() throws {
        let movements = InMemoryMovementRepository()
        let undone = try makeLunch()

        let model = fixture.makeModel(undone: undone, movements: movements, clock: clock)
        model.keep()

        model.close()

        #expect(movements.stored.isEmpty)
        #expect(fixture.unsavedStore.isEmpty)
    }

    @Test("the pad that saved, still closing, does not forget the one that comes back")
    func survivesTheClosingPad() async throws {
        let closing = fixture.makeModel(clock: clock)
        let observing = await closing.open()
        defer { observing.cancel() }
        closing.type(.one, .eight)
        let saved = try #require(await closing.save(in: fixture.transport.id))
        fixture.makeModel(undone: saved, clock: clock).keep()

        closing.close()

        #expect(!fixture.unsavedStore.isEmpty)
    }

    @Test("it opens with what was saved also when its file cannot be written")
    func opensWithoutItsFile() throws {
        let missingFolder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let unwritableStore = UnsavedMovementStore(file: missingFolder.appending(path: "pad.json"))
        let undone = try makeLunch()

        let model = fixture.makeModel(undone: undone, unsavedStore: unwritableStore, clock: clock)
        model.keep()

        #expect(unwritableStore.isEmpty)
        #expect(model.typedAmount.shown == "18")
        #expect(model.prompt == .askCategoryAgain)
    }

    @Test("after \"Ya lo habías anotado\", another Amount is another Movement, with the hour of its tap")
    func forgetsTheHourOfAnotherMovement() async throws {
        let movements = InMemoryMovementRepository()
        let undone = try makeLunch()
        let model = fixture.makeModel(undone: undone, movements: movements, clock: clock)
        model.keep()
        let kept = try #require(fixture.unsavedStore.load())
        // Saved before the system closed the app, and changed since.
        movements.changeElsewhere(
            Movement(
                id: kept.movementID, type: .spend, amount: undone.amount, description: "Cena",
                occurredAt: undone.occurredAt, accountID: undone.accountID, categoryID: nil))
        let observing = await model.open()
        defer { observing.cancel() }
        _ = await model.save(in: fixture.food.id)
        try #require(model.prompt == .alreadyNoted)

        model.type(.zero)
        #expect(model.prompt == .askCategory)
        let saved = try #require(await model.save(in: fixture.food.id))

        #expect(
            try saved.occurredAt == OccurredAt(year: 2026, month: 12, day: 28, hour: 13, minute: 47, second: 0))
    }

    /// S/ 18.00, "Almuerzo", on 28 December 2026 at 13:45:10 unless another is given.
    private func makeLunch(cents: Int64 = 1_800, at occurredAt: OccurredAt? = nil) throws -> Movement {
        Movement(
            id: MovementID("A"), type: .spend, amount: try Amount(cents: cents), description: "Almuerzo",
            occurredAt: try occurredAt ?? OccurredAt(year: 2026, month: 12, day: 28, hour: 13, minute: 45, second: 10),
            accountID: fixture.bankAccount.id, categoryID: fixture.transport.id)
    }
}
