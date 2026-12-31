import CoreDomain
import CoreTesting
import Testing

/// What a save checks against the Spend and the Loans stored at that moment.
struct SplitSavingTests {
    @Test("a Spend that changed is refused before anything else")
    func refusesChangedSpend() throws {
        let stored = try SplitFixture.lunch(cents: 9_000)

        #expect(throws: DomainError.changedSinceShown) { try split(among: [], over: stored) }
    }

    @Test("a Spend dated after today is refused, and one of today is not")
    func refusesTomorrow() throws {
        let lunch = try SplitFixture.lunch()

        #expect(throws: DomainError.occurredAfterToday) { try split(over: lunch, today: "2026-12-19") }
        #expect(throws: Never.self) { try split(over: lunch, today: "2026-12-20") }
    }

    @Test("the date after today goes after every other refusal")
    func refusesDateLast() throws {
        let everything = try [SplitPerson.fixture("Ana", cents: 8_000)]

        #expect(throws: DomainError.splitRefused(.zeroOwnShare)) {
            try split(among: everything, over: SplitFixture.lunch(), today: "2026-12-19")
        }
    }

    @Test("a Person already known keeps the name they are shown with, and their changed Share")
    func usesKnownName() throws {
        let split = try split(
            among: [.fixture("ana torres", cents: 1_000), .fixture("luis")], over: SplitFixture.lunch())

        #expect(split.shares.others.map(\.person.name) == ["Ana Torres", "luis"])
        #expect(split.shares.others.map(\.amount.cents) == [1_000, 3_500])
    }

    private func split(
        among people: [SplitPerson]? = nil, over stored: Movement, today: String = "2026-12-28"
    ) throws -> Split {
        try Split(
            saving: people ?? [.fixture("Ana")], of: SplitFixture.lunch(), over: stored,
            knownIn: LoanLedger(AnaLoans.both()), today: .fixture(today))
    }
}
