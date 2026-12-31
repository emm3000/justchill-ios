import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// "Guardar el pago". `docs/product/debts.md`, "The pad of a Payment".
@Suite(.timeLimit(.minutes(1)))
struct NewPaymentSaveTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it writes a Payment on each debt it reaches, all alike, in cash and now when nothing else was chosen")
    func savesOnEachLoan() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let (model, observing) = await openModel(loans, typing: "200")
        defer { observing.cancel() }

        let saved = try #require(await model.save())

        #expect(saved.map(\.loanID) == [LoanID("concert"), LoanID("lunch")])
        #expect(saved.map(\.amount.cents) == [12_500, 7_500])
        #expect(saved.map(\.method) == [.cash, .cash])
        #expect(try saved.map(\.paidAt) == Array(repeating: .fixture("2026-12-28 12:00:00"), count: 2))
        #expect(saved.map(\.note) == ["", ""])
        #expect(loans.stored.total(.lent) == (try Amount(cents: 4_500)))
    }

    @Test("it writes the method, the day and the note that were chosen")
    func savesDetails() async throws {
        let (model, observing) = await openModel(fixture.makeRepository(try AnaLoans.both()), typing: "20")
        defer { observing.cancel() }
        model.pick(.transfer)
        model.pickDay(try .fixture("2026-12-27"))
        model.changeNote(to: " Yape ")

        let saved = try #require(await model.save()?.first)

        #expect(saved.method == .transfer)
        #expect(try saved.paidAt == .fixture("2026-12-27 12:00:00"))
        #expect(saved.note == "Yape")
    }

    @Test(
        "saved past midnight, an untouched day is the new one and a picked day stays",
        arguments: [(nil, "2026-12-29 00:05:00"), ("2026-12-28", "2026-12-28 00:05:00")])
    func datesSave(picked: String?, expected: String) async throws {
        // 28 Dec 2026, 23:59 in Lima.
        let clock = try MovableClock("2026-12-29T04:59:00Z")
        let loans = fixture.makeRepository(try AnaLoans.both(), clock: clock)
        let (model, observing) = await openModel(loans, typing: "20", clock: clock)
        defer { observing.cancel() }
        if let picked { model.pickDay(try .fixture(picked)) }

        try clock.move(to: "2026-12-29T05:05:00Z")

        #expect(try await model.save()?.first?.paidAt == .fixture(expected))
    }

    @Test("a second tap while it saves writes once, and meanwhile nothing can be changed")
    func savesOnce() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let loans = fixture.makeRepository(try AnaLoans.both(), writeGate: gate)
        let (model, observing) = await openModel(loans, typing: "20")
        defer { observing.cancel() }
        let today = model.day

        let firstTap = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }
        #expect(!model.canSave)
        #expect(await model.save() == nil)
        model.type("1")
        model.clear()
        model.fillWithEverything()
        model.fillWithHalf()
        model.pick(.transfer)
        model.pickDay(try .fixture("2026-12-01"))
        model.changeNote(to: "Yape")
        opening.finish()

        #expect(await firstTap.value?.count == 1)
        #expect(loans.stored.total(.lent) == (try Amount(cents: 22_500)))
        #expect(model.typedAmount.shown == "20")
        #expect(model.method == .cash)
        #expect(model.day == today)
        #expect(model.noteText.isEmpty)
    }

    @Test("once it is saved the figures do not move, and a new tap writes nothing")
    func staysStillAfterSave() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeNewPaymentModel(loans: loans)
        let observing = await model.open()
        model.type("245")

        _ = await model.save()
        // The read ends after it has told the pad of the save.
        loans.failLedgerReads(with: .storageFailure)
        await observing.value

        #expect(model.amountAnswer == .settles)
        #expect(!model.acceptsTaps)
        #expect(await model.save() == nil)
        #expect(loans.stored.total(.lent) == nil)
    }

    @Test("debts that changed while the pad was open write nothing, and it shows the new ones")
    func refusesChangedLoans() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeNewPaymentModel(loans: loans)
        let observing = await model.open()
        // The pad is not told of what comes next, as when the change and the tap arrive at once.
        observing.cancel()
        await observing.value
        model.type("20")
        let concert = try AnaLoans.concert().loan
        try await loans.edit(concert, with: LoanChanges(principal: try Amount(cents: 17_000)))
        let changed = loans.stored

        #expect(await model.save() == nil)

        #expect(loans.stored == changed)
        #expect(model.answer == .loansChanged)
        #expect(model.shownLoans == changed.loans(with: fixture.ana.key, .lent))
        #expect(model.shownLoans?.balance.open == (try Amount(cents: 23_500)))
        #expect(await model.save()?.count == 1)
    }

    @Test("a save that failed says so and keeps what was typed, and the next try can save")
    func triesAgain() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans, typing: "20")
        defer { observing.cancel() }

        #expect(await model.save() == nil)
        #expect(model.answer == .saveFailed)
        #expect(model.typedAmount.shown == "20")
        loans.stopFailing()

        #expect(await model.save()?.total.cents == 2_000)
        #expect(model.answer == nil)
    }

    @Test("the failure leaves when the Amount changes, and not with a key that leaves it the same")
    func forgetsFailure() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans, typing: "20")
        defer { observing.cancel() }
        _ = await model.save()

        model.press(.decimalPoint)
        #expect(model.answer == .saveFailed)
        model.type("5")

        #expect(model.answer == nil)
    }

    @Test("a save cancelled half way is no failure, and the pad takes taps again")
    func forgetsCancelledSave() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans, typing: "20")
        defer { observing.cancel() }

        let tap = Task { await model.save() }
        tap.cancel()

        #expect(await tap.value == nil)
        #expect(model.answer == nil)
        #expect(model.canSave)
    }

    @Test(
        "each answer says what the document says",
        arguments: [
            (NewPaymentModel.Answer.saveFailed, "No se guardó. Prueba otra vez", PadLine.Tone.failure),
            (.loansChanged, "Las deudas cambiaron. Mira a dónde va", .attention),
            (.notSavedAnymore, "Ya no está guardado", .normal),
        ])
    func says(answer: NewPaymentModel.Answer, text: String, tone: PadLine.Tone) {
        #expect(answer.text == text)
        #expect(answer.tone == tone)
    }

    @Test(
        "the message adds up the Payments of the save, and says who paid",
        arguments: [
            (LoanDirection.lent, "Guardaste S/ 200.00 que te pagó Ana Torres"),
            (.borrowed, "Guardaste S/ 200.00 que le pagaste a Ana Torres"),
        ])
    func saysSaved(direction: LoanDirection, expected: String) throws {
        let payments = try LoanWithPayments.fixture(
            "a", cents: 20_000, on: "2026-12-01", paid: [(12_500, "2026-12-28"), (7_500, "2026-12-28")]
        ).payments

        #expect(SavedLoanText(payments, with: fixture.ana, direction).text.withPlainSpaces == expected)
    }

    private func openModel(
        _ loans: InMemoryLoanRepository, typing amount: String, clock: (any WallClock)? = nil
    ) async -> (NewPaymentModel, Task<Void, Never>) {
        let model = fixture.makeNewPaymentModel(loans: loans, clock: clock)
        let observing = await model.open()
        model.type(amount)
        return (model, observing)
    }
}
