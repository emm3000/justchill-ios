import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct EditMovementChangeTests {
    private let fixture: EditMovementFixture

    init() throws {
        fixture = try EditMovementFixture()
    }

    @Test("another Amount is a change, and typing the stored one again is none")
    func changesAmount() async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(!model.hasChanges)

        model.changeAmount(to: try Amount(cents: 2_500))
        #expect(model.hasChanges)
        #expect(try model.edited?.movement.amount == Amount(cents: 2_500))
        model.changeAmount(to: try Amount(cents: 1_800))

        #expect(!model.hasChanges)
    }

    @Test("a zero Amount keeps the one there was")
    func ignoresZero() async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))

        model.changeAmount(to: .zero)

        #expect(try model.edited?.movement.amount == Amount(cents: 2_500))
    }

    @Test("\"Dejar como estaba\" puts every value back")
    func forgetsChanges() async throws {
        let lunch = try fixture.makeLunch()
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [lunch]))
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeAmount(to: try Amount(cents: 2_500))
        model.pick(fixture.salary)
        model.pick(fixture.cashAccount.id)
        model.pickDay(fixture.today)
        model.changeNote(to: "Cena")
        model.closeNote()

        model.forgetChanges()

        #expect(!model.hasChanges)
        #expect(model.edited?.movement == lunch)
    }

    @Test("a Category of the other type changes the type of the Movement, and without it the type stays")
    func changesTypeWithCategory() async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }

        model.pick(fixture.salary)
        #expect(model.edited?.movement.type == .income)
        #expect(model.edited?.category == fixture.salary)
        model.pick(nil)

        #expect(model.edited?.movement.type == .income)
        #expect(model.edited?.movement.categoryID == nil)
    }

    @Test(
        "a note loses the spaces at its ends, and only spaces is no note",
        arguments: [("  Menú con Ana ", "Menú con Ana"), ("   ", "")])
    func trimsNote(typed: String, shown: String) async throws {
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [try fixture.makeLunch()]))
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeNote(to: typed)
        model.closeNote()

        #expect(model.noteText == shown)
        #expect(model.edited?.movement.description == shown)
    }

    @Test("a note opened and closed is no change, though it is stored with spaces at its ends")
    func leavesUntouchedNote() async throws {
        let lunch = try fixture.makeLunch(note: "  Almuerzo ")
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [lunch]))
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeNote(to: "Almuerzo!")
        model.changeNote(to: "Almuerzo")
        model.closeNote()

        #expect(model.noteText == "Almuerzo")
        #expect(!model.hasChanges)
    }

    @Test("a note of 130 characters, from a copy, can lose one and cannot gain one")
    func shortensLongNote() async throws {
        let lunch = try fixture.makeLunch(note: String(repeating: "a", count: 130))
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [lunch]))
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeNote(to: String(repeating: "a", count: 131))
        #expect(model.isNoteRefused)
        #expect(model.noteText.count == 130)
        model.changeNote(to: String(repeating: "a", count: 129))

        #expect(!model.isNoteRefused)
        #expect(model.noteText.count == 129)
    }

    @Test("a Movement dated after today opens the date picker on now")
    func opensPickerOnNow() async throws {
        let tomorrow = try fixture.makeLunch(day: 29)
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [tomorrow]))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.pickedDate == fixture.mondayAfternoon.now)
    }

    @Test("at midnight today moves, and the day of the Movement does not")
    func movesToday() async throws {
        let clock = try MovableClock("2026-12-28T20:00:00Z")
        let lunch = try fixture.makeLunch(day: 28)
        let model = fixture.makeModel(movements: InMemoryMovementRepository(movements: [lunch]), clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }

        try clock.move(to: "2026-12-29T05:00:00Z")
        model.dayChanged()

        #expect(try model.today == Day(year: 2026, month: 12, day: 29))
        #expect(model.edited?.movement == lunch)
        #expect(!model.hasChanges)
    }
}
