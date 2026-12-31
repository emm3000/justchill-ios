import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// "Guardar cambios" on the page of a debt, and the line above it. `docs/product/debts.md`, "The pages that edit".
@Suite(.timeLimit(.minutes(1)))
struct EditLoanSaveTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it writes what was changed, with another day at the hour it had")
    func saves() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.changePrincipal(to: try Amount(cents: 20_000))
        model.changeInterest(to: "7.5")
        model.changeNote(to: "Pasajes")
        model.pickDay(try .fixture("2026-11-23"))

        #expect(await model.save())

        let stored = try #require(loans.stored.loan(LoanID("concert")))
        #expect(stored.loan.principal.cents == 20_000)
        #expect(stored.loan.interest.basisPoints == 750)
        #expect(stored.loan.totalDue.cents == 21_500)
        #expect(stored.loan.note == "Pasajes")
        #expect(stored.loan.lentAt == (try .fixture("2026-11-23 12:00:00")))
        #expect(stored.paid.cents == 5_500)
    }

    @Test("it can go down to what was paid, and not one cent below", arguments: [(5_500, true), (5_499, false)])
    func stopsAtPaid(cents: Int64, fits: Bool) async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }

        model.changePrincipal(to: try Amount(cents: cents))

        #expect(model.canSave == fits)
        #expect(await model.save() == fits)
        #expect(loans.stored.loan(LoanID("concert"))?.loan.principal.cents == (fits ? cents : 18_000))
        #expect(
            model.answer?.text.withPlainSpaces
                == (fits ? nil : "Ana ya te dio S/ 55.00. La deuda no puede ser menor"))
    }

    @Test("with no Interest, S/ 200.00 are less than the S/ 210.00 already given")
    func refusesWithoutInterest() async throws {
        let withInterest = try LoanWithPayments.fixture(
            "a", .borrowed, cents: 20_000, interest: Interest(stored: 1_000), totalDue: 22_000, on: "2026-12-01",
            paid: [(21_000, "2026-12-02")])
        let model = fixture.makeEditLoanModel("a", loans: fixture.makeRepository([withInterest]))
        let observing = await model.open()
        defer { observing.cancel() }

        model.changeInterest(to: "")

        #expect(!model.canSave)
        #expect(
            model.answer?.text.withPlainSpaces == "Ya le diste S/ 210.00 a Ana. La deuda no puede ser menor")
    }

    @Test("the refusal leaves when the value fits, and each value that does not fit is said again")
    func saysEachRefusal() async throws {
        let (model, observing) = await openModel(fixture.makeRepository(try AnaLoans.both()))
        defer { observing.cancel() }

        model.changePrincipal(to: try Amount(cents: 5_000))
        #expect(model.answersGiven == 1)
        model.changePrincipal(to: try Amount(cents: 4_000))
        #expect(model.answersGiven == 2)
        model.changePrincipal(to: try Amount(cents: 6_000))

        #expect(model.answer == nil)
        #expect(model.answersGiven == 2)
    }

    @Test("a debt that came with more paid than due says nothing until something is changed")
    func waitsForChange() async throws {
        let overpaid = try LoanWithPayments.fixture("a", cents: 1_000, on: "2026-12-01", paid: [(1_001, "2026-12-02")])
        let model = fixture.makeEditLoanModel("a", loans: fixture.makeRepository([overpaid]))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.answer == nil)
        model.changeNote(to: "Pan")

        #expect(model.answer != nil)
        #expect(!model.canSave)
    }

    @Test("a failed save says so each time, keeps the changes, and leaves with the next change")
    func triesAgain() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.changeNote(to: "Pasajes")

        #expect(await model.save() == false)
        #expect(await model.save() == false)
        #expect(model.answer?.text == "No se guardó. Prueba otra vez")
        #expect(model.answersGiven == 2)
        model.changeNote(to: "Pasaje")
        #expect(model.answer == nil)
        loans.stopFailing()

        #expect(await model.save())
        #expect(loans.stored.loan(LoanID("concert"))?.loan.note == "Pasaje")
    }

    @Test("a debt dated after today is refused until another day is picked")
    func refusesTomorrow() async throws {
        let loans = fixture.makeRepository([try .fixture("a", cents: 100, on: "2026-12-29")])
        let model = fixture.makeEditLoanModel("a", loans: loans)
        let observing = await model.open()
        defer { observing.cancel() }
        model.changeNote(to: "Pan")

        #expect(await model.save() == false)
        #expect(model.answer?.text == "Ese día aún no llega. Elige otro")
        model.pickDay(fixture.today)

        #expect(model.answer == nil)
        #expect(await model.save())
    }

    @Test("a second tap while it saves writes once, and meanwhile nothing can be changed")
    func savesOnce() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let loans = fixture.makeRepository(try AnaLoans.both(), writeGate: gate)
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.changeNote(to: "Pasajes")

        let firstTap = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }
        #expect(await model.save() == false)
        #expect(await model.delete() == nil)
        for value in EditedValue.allCases { try value.change(model) }
        model.forgetChanges()
        #expect(loans.stored.loan(LoanID("concert"))?.loan.note == "Entradas al concierto")
        opening.finish()

        #expect(await firstTap.value)
        #expect(loans.stored.loans.count == 2)
        #expect(loans.stored.loan(LoanID("concert"))?.loan.note == "Pasajes")
        #expect(loans.stored.loan(LoanID("concert"))?.loan.principal.cents == 18_000)
    }

    @Test("once it is saved the page stays as it was until it leaves")
    func staysStillAfterSave() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeEditLoanModel(loans: loans)
        let observing = await model.open()
        model.changeNote(to: "Pasajes")
        let shown = model.edited

        _ = await model.save()
        // The read ends after it has told the page of the save.
        loans.failLedgerReads(with: .storageFailure)
        await observing.value

        #expect(model.edited == shown)
        #expect(!model.acceptsTaps)
        #expect(await model.save() == false)
    }

    @Test("a save cancelled half way is no failure, and the page takes taps again")
    func forgetsCancelledSave() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.changeNote(to: "Pasajes")

        let tap = Task { await model.save() }
        tap.cancel()

        #expect(await tap.value == false)
        #expect(model.answer == nil)
        #expect(model.canSave)
    }

    private func openModel(_ loans: InMemoryLoanRepository) async -> (EditLoanModel, Task<Void, Never>) {
        let model = fixture.makeEditLoanModel(loans: loans)
        return (model, await model.open())
    }
}
