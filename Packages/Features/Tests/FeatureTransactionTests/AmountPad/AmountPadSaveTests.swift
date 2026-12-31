import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct AmountPadSaveTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("a tap on a Category saves the Amount in it, today, with no note")
    func savesInCategory() async throws {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)

        let saved = await model.save(in: fixture.food.id)

        let stored = try #require(movements.stored.first)
        #expect(movements.stored.count == 1)
        #expect(saved == stored)
        #expect(stored.type == .spend)
        #expect(try stored.amount == Amount(cents: 1_800))
        #expect(stored.categoryID == fixture.food.id)
        #expect(stored.description.isEmpty)
        #expect(
            try stored.occurredAt == OccurredAt(year: 2026, month: 12, day: 15, hour: 12, minute: 0, second: 0))
    }

    @Test("an Income is saved as an Income")
    func savesIncome() async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }

        model.change(to: .income)
        model.type(.five)
        _ = await model.save(in: fixture.salary.id)

        #expect(movements.stored.map(\.type) == [.income])
    }

    @Test("changing the type keeps the Amount")
    func keepsAmountOnTypeChange() throws {
        let model = fixture.makeModel()
        model.type(.one, .eight)

        model.change(to: .income)

        #expect(model.type == .income)
        #expect(try model.typedAmount.amount == Amount(cents: 1_800))
    }

    @Test("holding delete clears the Amount")
    func clearsAmount() {
        let model = fixture.makeModel()
        model.type(.one, .eight)
        model.enterDecimalPoint()

        model.clear()

        #expect(model.typedAmount == TypedAmount())
    }

    @Test("the Movement goes to the Account of the latest one")
    func usesLastAccount() async {
        let movements = InMemoryMovementRepository(lastUsedAccountID: fixture.bankAccount.id)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        _ = await model.save(in: fixture.food.id)

        #expect(movements.stored.map(\.accountID) == [fixture.bankAccount.id])
    }

    @Test("with no Amount a tap on a Category saves nothing", arguments: [[], [Digit.zero]])
    func refusesNoAmount(typed: [Digit]) async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        typed.forEach(model.enter)

        let saved = await model.save(in: fixture.food.id)

        #expect(saved == nil)
        #expect(movements.stored.isEmpty)
    }

    @Test("of two quick taps, Transporte then Comida, only the first saves")
    func savesFirstOfTwoTaps() async {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let movements = InMemoryMovementRepository(writeGate: gate)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        let firstTap = Task { await model.save(in: fixture.transport.id) }
        await model.wait { !$0.acceptsTaps }
        let secondTap = Task { await model.save(in: fixture.food.id) }
        opening.finish()

        #expect(await firstTap.value?.categoryID == fixture.transport.id)
        #expect(await secondTap.value == nil)
        #expect(movements.stored.map(\.categoryID) == [fixture.transport.id])
    }

    @Test("while a save runs, keys and type change nothing")
    func ignoresKeysWhileSaving() async {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let model = fixture.makeModel(movements: InMemoryMovementRepository(writeGate: gate))
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)
        let tap = Task { await model.save(in: fixture.food.id) }
        await model.wait { !$0.acceptsTaps }

        model.type(.one)
        model.enterDecimalPoint()
        model.deleteLast()
        model.clear()
        model.change(to: .income)

        #expect(model.typedAmount.shown == "5")
        #expect(model.type == .spend)
        opening.finish()
        _ = await tap.value
    }

    @Test("after a save every tap is ignored until the pad is gone")
    func ignoresTapsAfterSave() async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)
        _ = await model.save(in: fixture.food.id)

        model.type(.one)
        let secondSave = await model.save(in: fixture.transport.id)

        #expect(!model.acceptsTaps)
        #expect(model.typedAmount.shown == "5")
        #expect(secondSave == nil)
        #expect(movements.stored.map(\.categoryID) == [fixture.food.id])
    }

    @Test("a failed save keeps the type and the Amount, and the pad takes taps again")
    func keepsWhatWasTyped() async {
        let movements = InMemoryMovementRepository(writeFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.change(to: .income)
        model.type(.one, .eight)

        let saved = await model.save(in: fixture.salary.id)

        #expect(saved == nil)
        #expect(model.type == .income)
        #expect(model.typedAmount.shown == "18")
        #expect(model.acceptsTaps)
    }

    @Test("after a failed save, a tap on any Category tries again")
    func triesAgain() async {
        let movements = InMemoryMovementRepository(writeFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)
        _ = await model.save(in: fixture.food.id)
        movements.stopFailing()

        _ = await model.save(in: fixture.transport.id)

        #expect(movements.stored.map(\.categoryID) == [fixture.transport.id])
    }

    @Test("a save cancelled half way is no failure, and the pad takes taps again")
    func forgetsCancelledSave() async {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(writeFailure: .storageFailure))
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        let tap = Task { await model.save(in: fixture.food.id) }
        tap.cancel()

        #expect(await tap.value == nil)
        #expect(model.prompt == .askCategory)
        #expect(model.acceptsTaps)
    }
}
