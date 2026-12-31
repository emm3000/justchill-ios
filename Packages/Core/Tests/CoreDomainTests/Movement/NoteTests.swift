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

    @Test("a note over 120 characters, from a copy, can be made shorter one by one")
    func takesShorterThanStored() {
        let stored = String(repeating: "a", count: 130)

        #expect(Note(String(repeating: "a", count: 129), replacing: stored)?.text.count == 129)
    }

    @Test("a note over 120 characters, from a copy, cannot grow or stay as long", arguments: [130, 131])
    func refusesNotShorterThanStored(count: Int) {
        let stored = String(repeating: "a", count: 130)

        #expect(Note(String(repeating: "b", count: count), replacing: stored) == nil)
    }

    @Test(
        "a line break just typed is taken out, and those that a copy brought stay",
        arguments: [
            ("Menú\ncon Ana", "Menú\ncon Ana!", "Menú\ncon Ana!"),
            ("Menú\ncon Ana", "Menú\ncon Ana\n", "Menú\ncon Ana"),
            ("Menú\ncon Ana", "Menú\n\ncon Ana", "Menú\ncon Ana"),
            ("Menú\r\ncon Ana", "Menú\r\ncon An", "Menú\r\ncon An"),
            ("Menú", "Menú\n", "Menú"),
            ("", "Menú\ncon\nAna", "MenúconAna"),
        ])
    func takesOutTypedLineBreaks(previous: String, typed: String, expected: String) {
        #expect(Note.withoutTypedLineBreaks(typed, replacing: previous) == expected)
    }

    @Test("a note of 121 characters is refused")
    func refusesLonger() {
        #expect(Note(String(repeating: "a", count: 121)) == nil)
    }
}
