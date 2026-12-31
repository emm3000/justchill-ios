import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct AmountPadNoteTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("the Movement is saved with the note")
    func savesNote() async {
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        model.changeNote(to: "  Menú con Ana ")
        _ = await model.save(in: fixture.food.id)

        #expect(movements.stored.map(\.description) == ["Menú con Ana"])
    }

    @Test("closing the note removes the spaces at its ends")
    func trimsOnClose() {
        let model = fixture.makeModel()
        model.changeNote(to: "  Menú con Ana ")

        model.closeNote()

        #expect(model.noteText == "Menú con Ana")
    }

    @Test("text past 120 characters is refused whole")
    func refusesLongText() {
        let model = fixture.makeModel()
        let full = String(repeating: "a", count: 120)
        model.changeNote(to: full)

        model.changeNote(to: full + "bc")

        #expect(model.noteText == full)
        #expect(model.isNoteRefused)
    }

    @Test("the refusal stays while the field goes back to the text it had")
    func keepsRefusal() {
        let model = fixture.makeModel()
        let full = String(repeating: "a", count: 120)
        model.changeNote(to: full)
        model.changeNote(to: full + "b")

        model.changeNote(to: full)

        #expect(model.isNoteRefused)
    }

    @Test("the next text that fits ends the refusal")
    func endsRefusal() {
        let model = fixture.makeModel()
        model.changeNote(to: String(repeating: "a", count: 121))

        model.changeNote(to: "a")

        #expect(!model.isNoteRefused)
    }

    @Test("a change of type keeps the note")
    func keepsNoteOnTypeChange() {
        let model = fixture.makeModel()
        model.changeNote(to: "Menú con Ana")

        model.change(to: .income)

        #expect(model.noteText == "Menú con Ana")
    }
}
