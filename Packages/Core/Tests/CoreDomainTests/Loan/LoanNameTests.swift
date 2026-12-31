import CoreDomain
import CoreTesting
import Testing

struct LoanNameTests {
    @Test("a note is told on one line")
    func joinsLines() throws {
        #expect(try loan(note: "Pan\n y  queso ").noteOnOneLine == "Pan y queso")
    }

    @Test("a note of only spaces is no note")
    func ignoresBlankNote() throws {
        let loan = try loan(note: " \n ")

        #expect(loan.noteOnOneLine == nil)
        #expect(loan.name == (try .day(.fixture("2026-12-02"))))
    }

    @Test("a note of 40 characters names its Loan whole")
    func keepsForty() throws {
        let note = String(repeating: "a", count: 40)

        #expect(try loan(note: note).name == .note(note))
    }

    @Test("a note of 41 is cut to 40")
    func cutsFortyOne() throws {
        let note = String(repeating: "a", count: 41)

        #expect(try loan(note: note).name == .note(String(repeating: "a", count: 40) + "…"))
    }

    @Test("a cut note has no space before the dots")
    func trimsTheCut() throws {
        let note = String(repeating: "a", count: 39) + " bc"

        #expect(try loan(note: note).name == .note(String(repeating: "a", count: 39) + "…"))
    }

    @Test("two Loans with the same note add their day")
    func addsTheDay() throws {
        let first = try loan("first", note: "Almuerzo", on: "2026-12-02")
        let second = try loan("second", note: "Almuerzo", on: "2026-12-12")
        let other = try loan("other", note: "Pasajes", on: "2026-12-12")
        let told = [first, second, other]

        #expect(first.name(among: told) == (try .noteAndDay("Almuerzo", .fixture("2026-12-02"))))
        #expect(other.name(among: told) == .note("Pasajes"))
        #expect(first.name(among: [first, other]) == .note("Almuerzo"))
    }

    private func loan(_ id: String = "loan", note: String, on day: String = "2026-12-02") throws -> Loan {
        try LoanWithPayments.fixture(id, cents: 100, note: note, on: day).loan
    }
}
