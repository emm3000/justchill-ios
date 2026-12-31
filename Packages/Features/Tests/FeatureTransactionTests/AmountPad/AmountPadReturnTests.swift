import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureTransaction

/// A second model over the same store stands for the app starting again.
@Suite(.timeLimit(.minutes(1)))
struct AmountPadReturnTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("the pad comes back with its type, Amount, Account, day and note")
    func comesBackAsItWas() async throws {
        let pickedDay = try Day(year: 2026, month: 12, day: 1)
        let closedByTheSystem = fixture.makeModel()
        closedByTheSystem.change(to: .income)
        closedByTheSystem.type(.one, .eight)
        closedByTheSystem.pick(fixture.bankAccount.id)
        closedByTheSystem.pickDay(pickedDay)
        closedByTheSystem.changeNote(to: "Menú con Ana")

        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.type == .income)
        #expect(model.typedAmount.shown == "18")
        #expect(model.account == fixture.bankAccount)
        #expect(model.day == pickedDay)
        #expect(model.noteText == "Menú con Ana")
    }

    @Test("the Amount comes back key by key", arguments: ["0", "0.", "18.", "18.05", "1,250.5", "9,999,999.99"])
    func keepsAmountAsTyped(shown: String) {
        let closedByTheSystem = fixture.makeModel()
        for key in shown where key != "," {
            if let digit = key.wholeNumberValue.flatMap(Digit.init) {
                closedByTheSystem.enter(digit)
            } else {
                closedByTheSystem.enterDecimalPoint()
            }
        }

        #expect(fixture.makeModel().typedAmount.shown == shown)
    }

    @Test("an untouched day is still the day of the tap that saves")
    func keepsDayUntouched() async throws {
        // 31 Aug, 23:59 in Lima.
        let clock = try MovableClock("2026-09-01T04:59:00Z")
        let movements = InMemoryMovementRepository()
        fixture.makeModel(clock: clock).type(.five)

        try clock.move(to: "2026-09-01T05:05:00Z")
        let model = fixture.makeModel(movements: movements, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }
        _ = await model.save(in: fixture.food.id)

        #expect(
            try movements.stored.map(\.occurredAt) == [
                OccurredAt(year: 2026, month: 9, day: 1, hour: 0, minute: 5, second: 0)
            ])
    }

    @Test("a note left open comes back closed, without the spaces at its ends")
    func trimsNoteLeftOpen() {
        fixture.makeModel().changeNote(to: "  Menú con Ana ")

        #expect(fixture.makeModel().noteText == "Menú con Ana")
    }

    @Test("a pad opened with nothing typed comes back too")
    func keepsUntouchedPad() {
        fixture.makeModel().keep()

        #expect(!fixture.unsavedStore.isEmpty)
    }

    @Test("a model that no screen opened leaves nothing behind")
    func buildingWritesNothing() {
        _ = fixture.makeModel()

        #expect(fixture.unsavedStore.isEmpty)
    }

    @Test("closing the pad forgets what was typed")
    func forgetsOnClose() {
        let model = fixture.makeModel()
        model.type(.one, .eight)

        model.close()

        #expect(fixture.unsavedStore.isEmpty)
        #expect(fixture.makeModel().typedAmount == TypedAmount())
    }

    @Test("a Restore forgets a pad that the system closed and nobody opened again")
    func forgetsUnopenedPad() {
        fixture.makeModel().type(.one, .eight)

        fixture.unsavedStore.forget()

        #expect(fixture.makeModel().typedAmount == TypedAmount())
    }

    @Test("saving forgets what was typed")
    func forgetsOnSave() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)

        _ = await model.save(in: fixture.food.id)

        #expect(fixture.unsavedStore.isEmpty)
        #expect(fixture.makeModel().typedAmount == TypedAmount())
    }

    @Test("a refused note changes nothing of what comes back, so nothing is written")
    func keepsNothingOfRefusedNote() {
        let model = fixture.makeModel()

        model.changeNote(to: String(repeating: "a", count: 121))
        #expect(model.isNoteRefused)
        #expect(fixture.unsavedStore.isEmpty)
        model.closeNote()

        #expect(!model.isNoteRefused)
        #expect(fixture.unsavedStore.isEmpty)
    }

    @Test("a note closed after the save does not bring the pad back")
    func keepsNothingAfterSave() async {
        let model = fixture.makeModel()
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)
        model.changeNote(to: " Menú con Ana ")
        #expect(await model.save(in: fixture.food.id) != nil)

        model.closeNote()

        #expect(model.noteText == "Menú con Ana")
        #expect(fixture.unsavedStore.isEmpty)
    }

    @Test("after a failed save the pad still comes back")
    func keepsAfterFailedSave() async {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(writeFailure: .storageFailure))
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.one, .eight)

        _ = await model.save(in: fixture.food.id)

        #expect(fixture.makeModel().typedAmount.shown == "18")
    }

    @Test("a file that cannot be read counts as nothing kept")
    func ignoresUnreadableFile() throws {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try Data("not a pad".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }

        #expect(UnsavedMovementStore(file: file).isEmpty)
    }
}
