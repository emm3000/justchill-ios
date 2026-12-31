import CoreDomain
import Testing

struct NoteTests {
    @Test("a note loses the spaces at its ends")
    func trimsEnds() throws {
        let note = try #require(Note("  Menú con Ana "))

        #expect(note.text == "Menú con Ana")
    }

    @Test("a note of only spaces is no note")
    func onlySpaces() {
        #expect(Note("   ") == Note.none)
    }

    @Test("a note of 120 characters is taken")
    func takesLongest() {
        #expect(Note(String(repeating: "a", count: 120)) != nil)
    }

    @Test("a note of 121 characters is refused")
    func refusesLonger() {
        #expect(Note(String(repeating: "a", count: 121)) == nil)
    }
}
