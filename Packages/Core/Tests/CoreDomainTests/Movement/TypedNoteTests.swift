import CoreDomain
import Testing

struct TypedNoteTests {
    @Test("the spaces at its ends stay while it is typed, and closing it removes them")
    func trimsOnClose() {
        var typed = TypedNote()

        typed.change(to: "  Menú con Ana ")
        #expect(typed.text == "  Menú con Ana ")
        #expect(typed.note == Note("Menú con Ana"))

        typed.close()
        #expect(typed.text == "Menú con Ana")
    }

    @Test("text past 120 characters is refused whole")
    func refusesLongText() {
        let full = String(repeating: "a", count: 120)
        var typed = TypedNote(full)

        typed.change(to: full + "bc")

        #expect(typed.text == full)
        #expect(typed.isRefused)
    }

    @Test("the refusal stays while the field goes back to the text it had")
    func keepsRefusal() {
        let full = String(repeating: "a", count: 120)
        var typed = TypedNote(full)
        typed.change(to: full + "b")

        typed.change(to: full)

        #expect(typed.isRefused)
    }

    @Test("the next text that fits ends the refusal")
    func endsRefusal() {
        var typed = TypedNote()
        typed.change(to: String(repeating: "a", count: 121))

        typed.change(to: "a")

        #expect(!typed.isRefused)
    }

    @Test("closing it ends the refusal")
    func forgetsRefusalOnClose() {
        var typed = TypedNote("Menú")
        typed.change(to: String(repeating: "a", count: 121))

        typed.close()

        #expect(!typed.isRefused)
        #expect(typed.text == "Menú")
    }
}
