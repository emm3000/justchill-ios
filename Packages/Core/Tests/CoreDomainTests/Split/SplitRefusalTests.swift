import CoreDomain
import CoreTesting
import Testing

/// "What is refused, in this order" of `docs/product/split.md`.
struct SplitRefusalTests {
    @Test("an Income is refused, also with nobody else")
    func refusesIncome() throws {
        #expect(try refusal(of: SplitFixture.lunch(.income), among: []) == .notASpend)
    }

    @Test("nobody else is refused, also with nothing to divide")
    func refusesNobodyElse() throws {
        #expect(try refusal(of: SplitFixture.lunch(cents: 0), among: []) == .nobodyElse)
    }

    @Test("a blank name is refused, also after \"Tú\"")
    func refusesBlankName() throws {
        #expect(try refusal(among: [stored("Tú"), stored(" \n")]) == .blankName)
    }

    @Test("\"Tú\" is refused by Person key, also twice", arguments: ["Tú", "tu", " TU "])
    func refusesUser(name: String) throws {
        #expect(try refusal(among: [stored(name), stored(name)]) == .personIsUser)
    }

    @Test("the same Person twice is refused by Person key, also with Shares above the Spend")
    func refusesRepeated() throws {
        let people = [stored("Ana Torres", cents: 9_000), stored("ana  torres")]

        #expect(try refusal(among: people) == .repeatedPerson)
    }

    @Test("Shares above the Spend are refused with the difference, also with a zero Share")
    func refusesExcess() throws {
        #expect(
            try refusal(among: [stored("Ana", cents: 8_001), stored("Beto")])
                == .sharesAboveSpend(by: Amount(cents: 1)))
    }

    @Test("a zero Share is refused, also with the user's at zero")
    func refusesZeroShare() throws {
        #expect(try refusal(among: [stored("Ana", cents: 8_000), stored("Beto")]) == .zeroShare)
        #expect(try refusal(of: SplitFixture.lunch(cents: 2), among: [stored("Ana"), stored("Beto")]) == .zeroShare)
    }

    @Test("the user's Share at zero is refused, and one cent is enough")
    func refusesZeroOwnShare() throws {
        #expect(try refusal(among: [stored("Ana", cents: 8_000)]) == .zeroOwnShare)
        #expect(try refusal(among: [stored("Ana", cents: 7_999)]) == nil)
    }

    /// Nil when the Split can be done.
    private func refusal(of spend: Movement? = nil, among people: [SplitPerson]) throws -> SplitRefusal? {
        do {
            _ = try Split(of: spend ?? SplitFixture.lunch(), among: people)
            return nil
        } catch DomainError.splitRefused(let refusal) {
            return refusal
        }
    }

    /// A Person as a copy can bring one, with a name that nobody could type.
    private func stored(_ name: String, cents: Int64? = nil) -> SplitPerson {
        SplitPerson(
            person: Person(name: name, key: PersonKey(name)), changedShare: cents.flatMap { try? Amount(cents: $0) })
    }
}
