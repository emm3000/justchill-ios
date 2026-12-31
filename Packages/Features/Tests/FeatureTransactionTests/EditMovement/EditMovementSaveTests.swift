import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct EditMovementSaveTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("a save writes what was changed")
    func saves() async throws {
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))
        model.pickDay(try Day(year: 2026, month: 11, day: 22))

        let isSaved = await model.save()

        #expect(isSaved)
        #expect(movements.stored == [try fixture.makeLunch(cents: 2_500, month: 11, day: 22)])
    }

    @Test("with no change there is nothing to save")
    func savesNoChange() async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(!model.canSave)
        #expect(await model.save() == false)
    }

    @Test("while it saves, a second tap, a change and a delete do nothing")
    func savesOnce() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let movements = InMemoryMovementRepository(movements: [try fixture.makeLunch()], writeGate: gate)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        let firstTap = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }
        let secondSave = await model.save()
        let deleted = await model.delete()
        model.changeAmount(to: try Amount(cents: 9_900))
        opening.finish()

        #expect(await firstTap.value)
        #expect(!secondSave)
        #expect(deleted == nil)
        #expect(movements.stored == [try fixture.makeLunch(cents: 2_500)])
        #expect(!model.acceptsTaps)
    }

    @Test("a save that failed says so and keeps what was changed, until the next change")
    func keepsChangesAfterFailure() async throws {
        let movements = InMemoryMovementRepository(
            movements: [try fixture.makeLunch()], writeFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        #expect(await model.save() == false)
        #expect(model.answer == .saveFailed)
        #expect(model.acceptsTaps)
        #expect(try model.edited?.movement.amount == Amount(cents: 2_500))
        model.pickDay(fixture.today)

        #expect(model.answer == nil)
    }

    @Test("after a save that failed, the next try saves")
    func triesAgain() async throws {
        let movements = InMemoryMovementRepository(
            movements: [try fixture.makeLunch()], writeFailure: .storageFailure)
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))
        _ = await model.save()
        movements.stopFailing()

        #expect(await model.save())
        #expect(movements.stored == [try fixture.makeLunch(cents: 2_500)])
    }

    @Test("a Movement dated after today is saved only once its day is today or before")
    func refusesDayAfterToday() async throws {
        let tomorrow = try fixture.makeLunch(day: 29)
        let movements = InMemoryMovementRepository(movements: [tomorrow])
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeNote(to: "Cena")
        model.closeNote()

        #expect(await model.save() == false)
        #expect(model.answer == .dayNotReached)
        #expect(movements.stored == [tomorrow])
        model.pickDay(fixture.today)

        #expect(await model.save())
        #expect(movements.stored == [try fixture.makeLunch(note: "Cena", day: 28)])
    }

    @Test("a Movement whose Account was deleted asks for another before it can be saved")
    func asksForAccount() async throws {
        let lunch = try fixture.makeLunch(accountID: AccountID("deleted"))
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [lunch]))
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(model.answer == nil)

        model.changeAmount(to: try Amount(cents: 2_000))
        #expect(model.answer == .missingAccount)
        #expect(!model.canSave)
        model.pick(fixture.cashAccount.id)

        #expect(model.answer == nil)
        #expect(model.canSave)
    }

    @Test("with no live Account there is none to choose")
    func saysNoAccounts() async throws {
        let model = fixture.makeModel(
            movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]),
            accounts: InMemoryAccountRepository(accounts: []))
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeAmount(to: try Amount(cents: 2_000))

        #expect(model.answer == .noAccounts)
    }
}
