import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// Whose debt it is, on its page. `docs/product/debts.md`, "The pages that edit" and "Names".
@Suite(.timeLimit(.minutes(1)))
struct EditLoanPersonTests {
    private let fixture: LoanFixture
    private let loans: InMemoryLoanRepository

    init() throws {
        fixture = try LoanFixture()
        loans = fixture.makeRepository(
            try AnaLoans.both() + [
                .fixture("luis", person: "Luis Ávila", cents: 99_900, on: "2026-12-01"),
                .fixture("rosa", .borrowed, person: "Rosa", cents: 8_000, on: "2026-12-01"),
            ])
    }

    @Test(
        "the label of the Person is the one of the direction",
        arguments: [(LoanDirection.lent, "A quién"), (.borrowed, "Quién te prestó")])
    func labels(direction: LoanDirection, expected: String) {
        #expect(direction.whoLabel == expected)
    }

    @Test("the Person on the page goes first, then the rest as the pad offers them")
    func offersPeople() async {
        let (model, observing) = await openModel()
        defer { observing.cancel() }

        #expect(model.people.map(\.name) == ["Ana Torres", "Luis Ávila", "Rosa"])
        model.pick(model.people[2])

        #expect(model.people.map(\.name) == ["Rosa", "Luis Ávila", "Ana Torres"])
    }

    @Test("moved to another Person, the debt takes its Payments with it")
    func movesWithPayments() async throws {
        let (model, observing) = await openModel()
        defer { observing.cancel() }

        model.pick(model.people[1])
        #expect(await model.save())

        let concert = try #require(loans.stored.loan(LoanID("concert")))
        #expect(concert.loan.person.name == "Luis Ávila")
        #expect(concert.paid.cents == 5_500)
        #expect(loans.stored.loans(with: fixture.ana.key, .lent)?.balance.open?.cents == 12_000)
    }

    @Test("a known name typed in another way takes the name they are shown with")
    func recognizesKnownPerson() async {
        let (model, observing) = await openModel()
        defer { observing.cancel() }

        #expect(model.pick(typed: "luis avila"))

        #expect(model.edited?.person.name == "Luis Ávila")
    }

    @Test("its own Person typed in another way changes the spelling of this debt")
    func changesSpelling() async {
        let (model, observing) = await openModel()
        defer { observing.cancel() }

        #expect(model.pick(typed: " ana torres "))
        #expect(model.people.first?.name == "ana torres")
        #expect(await model.save())

        #expect(loans.stored.loan(LoanID("concert"))?.loan.person.name == "ana torres")
    }

    @Test("a tap on the Person that is already on the page changes nothing, though another debt spells them otherwise")
    func keepsSpelling() async throws {
        let model = fixture.makeEditLoanModel(
            loans: fixture.makeRepository([
                try AnaLoans.concert(), try .fixture("new", person: "ANA TORRES", cents: 100, on: "2026-12-20"),
            ]))
        let observing = await model.open()
        defer { observing.cancel() }

        model.pick(try #require(model.people.first))

        #expect(!model.hasChanges)
        #expect(model.edited?.person.name == "Ana Torres")
    }

    @Test("\"Tú\" is refused, and the Person on the page stays", arguments: ["Tú", "tu", " TÚ "])
    func refusesUser(name: String) async {
        let (model, observing) = await openModel()
        defer { observing.cancel() }

        #expect(!model.pick(typed: name))

        #expect(!model.hasChanges)
        #expect(model.acceptsTaps)
    }

    @Test("a debt that a copy brought with \"Tú\" takes another change and keeps its name")
    func keepsStoredUser() async throws {
        let stored = fixture.makeRepository([try .fixture("copy", person: "Tú", cents: 100, on: "2026-12-01")])
        let model = fixture.makeEditLoanModel("copy", loans: stored)
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeNote(to: "Pan")
        #expect(await model.save())

        #expect(stored.stored.loan(LoanID("copy"))?.loan.person.name == "Tú")
    }

    private func openModel() async -> (EditLoanModel, Task<Void, Never>) {
        let model = fixture.makeEditLoanModel(loans: loans)
        return (model, await model.open())
    }
}
