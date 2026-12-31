import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// The table of states of the pad of a Payment in `docs/product/debts.md`.
@Suite(.timeLimit(.minutes(1)))
struct NewPaymentStatesTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("while what is left is read the pad works, says nothing of the Amount and cannot save")
    func worksWhileReading() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeNewPaymentModel(loans: loans)

        model.type("20")
        model.pick(.transfer)
        model.fillWithEverything()

        #expect(model.phase == .reading)
        #expect(model.typedAmount.shown == "20")
        #expect(model.method == .transfer)
        #expect(model.amountAnswer == nil)
        #expect(!model.canSave)
        #expect(await model.save() == nil)
        #expect(try loans.stored.loans == AnaLoans.both())
    }

    @Test("when it cannot be read it says so, and what was typed is there after reading again")
    func readsAgain() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), ledgerFailure: .storageFailure)
        let model = fixture.makeNewPaymentModel(loans: loans)
        model.type("20")
        await model.observe()
        #expect(model.phase == .failed)
        #expect(model.amountAnswer == nil)
        #expect(!model.canSave)
        let failedAttempt = model.readAttempt

        loans.stopFailing()
        model.readAgain()
        #expect(model.phase == .reading)
        #expect(model.readAttempt != failedAttempt)
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.typedAmount.shown == "20")
        #expect(model.canSave)
    }

    @Test("each failed read of what is left is told, also one like the one before")
    func tellsEachFailedRead() async {
        let model = fixture.makeNewPaymentModel(loans: fixture.makeRepository(ledgerFailure: .storageFailure))

        await model.observe()
        #expect(model.failedReads == 1)
        model.readAgain()
        await model.observe()

        #expect(model.failedReads == 2)
    }

    @Test("a later read that fails leaves the pad as it was, and is not told")
    func keepsPadOnLaterFailure() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeNewPaymentModel(loans: loans)
        let observing = await model.open()

        loans.failLedgerReads(with: .storageFailure)
        await observing.value

        #expect(try model.shownLoans?.loans == AnaLoans.both())
        #expect(model.failedReads == 0)
    }

    @Test("only the debts of its direction are paid, and the title has the name as it is shown")
    func showsItsDirection() async throws {
        let borrowed = try LoanWithPayments.fixture(
            "latest", .borrowed, person: "ANA TORRES", cents: 4_000, on: "2026-12-14")
        let model = fixture.makeNewPaymentModel(
            .borrowed, loans: fixture.makeRepository(try AnaLoans.both() + [borrowed]))
        let observing = await model.open()
        defer { observing.cancel() }

        #expect(model.shownLoans?.loans == [borrowed])
        #expect(model.direction.paymentTitle(with: model.person) == "Le pagaste a ANA TORRES")
    }

    @Test("a debt changed elsewhere changes what the pad shows")
    func followsLoans() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeNewPaymentModel(loans: loans)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type("245")

        _ = try await loans.delete(LoanID("lunch"))
        await model.wait { $0.shownLoans?.loans.count == 1 }

        #expect(model.amountAnswer == .aboveBalance(try Amount(cents: 12_500)))
        #expect(!model.canSave)
    }

    @Test("past midnight an untouched day is the new today")
    func movesToday() throws {
        // 28 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2026-12-29T04:59:00Z")
        let model = fixture.makeNewPaymentModel(loans: fixture.makeRepository(), clock: clock)

        try clock.move(to: "2026-12-29T05:00:00Z")
        model.dayChanged()

        #expect(try model.today == .fixture("2026-12-29"))
        #expect(model.day == model.today)
    }

    @Test("a note that does not fit is refused, and closing it removes its outer spaces")
    func typesNote() {
        let model = fixture.makeNewPaymentModel(loans: fixture.makeRepository())
        model.changeNote(to: " Yape ")

        model.changeNote(to: String(repeating: "a", count: 121))
        #expect(model.isNoteRefused)
        #expect(model.noteText == " Yape ")

        model.closeNote()
        #expect(!model.isNoteRefused)
        #expect(model.noteText == "Yape")
    }

    @Test(
        "the detail of the method says how it was paid",
        arguments: [(PaymentMethod.cash, "Efectivo"), (.transfer, "Transferencia")])
    func showsMethod(method: PaymentMethod, name: String) {
        let detail = PadDetail.method(method) {}

        #expect(detail.text == name)
        #expect(detail.spokenText == "Cómo: \(name)")
        #expect(detail.hint == "Cambiar cómo se pagó")
    }

    @Test(
        "each direction has its title and its action",
        arguments: [
            (LoanDirection.lent, "Ana Torres te pagó", "Me pagó"),
            (.borrowed, "Le pagaste a Ana Torres", "Ya le pagué"),
        ])
    func names(direction: LoanDirection, title: String, action: String) {
        #expect(direction.paymentTitle(with: fixture.ana) == title)
        #expect(direction.addPayment == action)
    }
}
