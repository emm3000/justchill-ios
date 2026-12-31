import CoreDomain
import CoreTesting
import Testing

/// What a Split leaves in the Spend and in each Loan. `docs/product/split.md`.
struct SplitTests {
    @Test("the Spend keeps everything but its Amount, which goes down to the user's Share")
    func leavesOwnShare() throws {
        let split = try Split(of: SplitFixture.lunch(), among: friends())

        #expect(split.spend == (try SplitFixture.lunch(cents: 2_000)))
        #expect(split.whole == (try SplitFixture.lunch()))
        #expect(split.owed.cents == 6_000)
    }

    @Test("each other Person gets a Loan of their Share, lent, with no Interest and the date of the Spend")
    func makesLoans() throws {
        let loans = try Split(of: SplitFixture.lunch(), among: friends()).loans(categoryName: "Comida")

        #expect(loans.map(\.person) == (try friends().map(\.person)))
        #expect(loans.map(\.direction) == [.lent, .lent, .lent])
        #expect(loans.map(\.principal.cents) == [2_000, 2_000, 2_000])
        #expect(loans.map(\.interest) == [.none, .none, .none])
        #expect(loans.map(\.totalDue.cents) == [2_000, 2_000, 2_000])
        #expect(loans.map(\.note) == ["Almuerzo", "Almuerzo", "Almuerzo"])
        let lunchTime = try OccurredAt.fixture("2026-12-20 13:45:00")
        #expect(loans.map(\.lentAt) == [lunchTime, lunchTime, lunchTime])
        #expect(Set(loans.map(\.id)).count == 3)
    }

    @Test("a changed Share is the Loan of that Person alone")
    func lendsChangedShare() throws {
        let people = try [SplitPerson.fixture("Ana", cents: 2_000), .fixture("Luis")]

        let split = try Split(of: SplitFixture.lunch(cents: 4_500), among: people)

        #expect(split.loans(categoryName: nil).map(\.principal.cents) == [2_000, 1_250])
        #expect(split.owed.cents == 3_250)
        #expect(split.spend.amount.cents == 1_250)
    }

    @Test(
        "a Split is named by the note without outer spaces, then by the Category, then by its own words",
        arguments: [
            (" Almuerzo\n", "Comida", "Almuerzo"),
            ("", "Comida", "Comida"),
            (" \n ", "Comida", "Comida"),
            ("", nil, "Gasto compartido"),
        ] as [(String, String?, String)])
    func namesSplit(note: String, categoryName: String?, name: String) throws {
        let lunch = try SplitFixture.lunch(note: note)

        #expect(lunch.splitName(categoryName: categoryName) == name)
        let loans = try Split(of: lunch, among: friends()).loans(categoryName: categoryName)
        #expect(loans.map(\.note) == [name, name, name])
    }

    @Test("a note longer than one that can be typed, which a copy can bring, goes whole to the Loan")
    func keepsLongNote() throws {
        let note = String(repeating: "a", count: Note.longestLength + 1)

        let loans = try Split(of: SplitFixture.lunch(note: note), among: friends()).loans(categoryName: nil)

        #expect(loans.first?.note == note)
    }

    @Test("what is left of a Spend can be split again")
    func splitsAgain() throws {
        let first = try Split(of: SplitFixture.lunch(), among: friends())

        let second = try Split(of: first.spend, among: [.fixture("Dana")])

        #expect(second.spend.amount.cents == 1_000)
        #expect(second.loans(categoryName: nil).map(\.principal.cents) == [1_000])
    }

    private func friends() throws -> [SplitPerson] {
        try [.fixture("Ana"), .fixture("Beto"), .fixture("Caro")]
    }
}
