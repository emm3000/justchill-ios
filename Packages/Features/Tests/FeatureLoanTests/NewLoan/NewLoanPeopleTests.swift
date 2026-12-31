import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// Who the pad of a new debt offers, and its table of states, in `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct NewLoanPeopleTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("while the people are read there is nobody to tap, and the Amount and the details already work")
    func worksWhileReading() throws {
        let model = fixture.makeNewLoanModel(loans: fixture.makeRepository(try AnaLoans.both()))

        model.type(.five)
        model.pickDay(try .fixture("2026-12-27"))
        model.changeNote(to: "Pasajes")

        #expect(model.phase == .reading)
        #expect(model.typedAmount.shown == "5")
        #expect(try model.day == .fixture("2026-12-27"))
        #expect(model.noteText == "Pasajes")
    }

    @Test("those of the direction chosen go first, the most left first, and then the rest")
    func ordersPeople() async throws {
        let model = fixture.makeNewLoanModel(
            loans: fixture.makeRepository(
                try AnaLoans.both() + [
                    .fixture("luis", person: "Luis", cents: 12_000, on: "2026-12-02"),
                    .fixture("juan", person: "Juan", cents: 5_000, on: "2026-11-01", paid: [(5_000, "2026-11-05")]),
                    .fixture("rosa", .borrowed, person: "Rosa", cents: 8_000, on: "2026-12-01"),
                ]))
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(model.people.map(\.name) == ["Ana Torres", "Luis", "Juan", "Rosa"])

        model.change(to: .borrowed)

        #expect(model.people.map(\.name) == ["Rosa", "Ana Torres", "Luis", "Juan"])
    }

    @Test("whoever is paid in the direction chosen goes as paid, also when something is open the other way")
    func ordersByChosenDirection() async throws {
        let model = fixture.makeNewLoanModel(
            loans: fixture.makeRepository([
                try .fixture("luis", person: "Luis", cents: 2_000, on: "2026-12-02"),
                try .fixture("juan", person: "Juan", cents: 5_000, on: "2026-11-01", paid: [(5_000, "2026-11-05")]),
                try .fixture("juan-2", .borrowed, person: "Juan", cents: 8_000, on: "2026-12-01"),
            ]))
        let observing = await model.open()
        defer { observing.cancel() }
        #expect(model.people.map(\.name) == ["Luis", "Juan"])

        model.change(to: .borrowed)

        #expect(model.people.map(\.name) == ["Juan", "Luis"])
    }

    @Test("when the people cannot be read, a name typed in \"Otra persona\" still saves")
    func savesWithoutPeople() async {
        let loans = fixture.makeRepository(ledgerFailure: .storageFailure)
        let model = fixture.makeNewLoanModel(loans: loans)
        await model.observe()
        #expect(model.phase == .failed)

        model.type(.five)
        #expect(model.openOtherPerson())
        model.changeName(to: "Ana Torres")
        let saved = await model.saveWithTypedName()

        #expect(saved?.person.name == "Ana Torres")
        #expect(loans.stored.loans.count == 1)
    }

    @Test("reading again goes back to reading, and what was typed stays")
    func readsAgain() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), ledgerFailure: .storageFailure)
        let model = fixture.makeNewLoanModel(loans: loans)
        model.type(.five)
        await model.observe()
        let failedAttempt = model.readAttempt

        loans.stopFailing()
        model.readAgain()
        #expect(model.phase == .reading)
        #expect(model.readAttempt != failedAttempt)
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.people == [fixture.ana])
        #expect(model.typedAmount.shown == "5")
    }

    @Test("each failed read of the people is told, also one like the one before")
    func tellsEachFailedRead() async {
        let model = fixture.makeNewLoanModel(loans: fixture.makeRepository(ledgerFailure: .storageFailure))

        await model.observe()
        #expect(model.failedReads == 1)
        model.readAgain()
        await model.observe()

        #expect(model.failedReads == 2)
    }

    @Test("a later read that fails leaves the people as they were, and is not told")
    func keepsPeopleOnLaterFailure() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeNewLoanModel(loans: loans)
        let observing = await model.open()

        loans.failLedgerReads(with: .storageFailure)
        await observing.value

        #expect(model.phase == .ready([fixture.ana]))
        #expect(model.failedReads == 0)
    }
}
