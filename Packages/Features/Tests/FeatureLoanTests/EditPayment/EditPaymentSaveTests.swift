import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// "Guardar cambios" on the page of a Payment, and the line above it. `docs/product/debts.md`, "The pages that edit".
@Suite(.timeLimit(.minutes(1)))
struct EditPaymentSaveTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test("it writes what was changed, with another day at the hour it had")
    func saves() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        for value in EditedPaymentValue.allCases { try value.change(model) }

        #expect(await model.save())

        let stored = try #require(storedPayment(in: loans))
        #expect(stored.amount.cents == 6_000)
        #expect(stored.method == .transfer)
        #expect(stored.paidAt == (try .fixture("2026-12-21 12:00:00")))
        #expect(stored.note == "Yape")
        #expect(stored.loanID == LoanID("concert"))
    }

    @Test(
        "it can fill its debt, less what the other Payments took, and not one cent more",
        arguments: [([], 18_000, "S/ 180.00"), ([10_000], 8_000, "S/ 80.00")] as [([Int64], Int64, String)])
    func stopsAtRoom(others: [Int64], room: Int64, text: String) async throws {
        let concert = try LoanWithPayments.fixture(
            "concert", cents: 18_000, note: "Entradas al concierto", on: "2026-11-22",
            paid: ([5_500] + others).map { ($0, "2026-12-20") })
        let loans = fixture.makeRepository([concert])
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }

        model.changeAmount(to: try Amount(cents: room + 1))
        #expect(!model.canSave)
        #expect(await model.save() == false)
        #expect(
            model.answer?.text(today: model.today).withPlainSpaces
                == "En Entradas al concierto caben \(text). Lo demás, anótalo como otro pago")
        model.changeAmount(to: try Amount(cents: room))
        #expect(model.answer == nil)
        #expect(await model.save())

        #expect(storedPayment(in: loans)?.amount.cents == room)
    }

    @Test("a debt with no note is named by its day in the refusal")
    func namesLoanByDay() async throws {
        let (model, observing) = await openModel(
            fixture.makeRepository([
                try .fixture("concert", cents: 18_000, on: "2026-11-22", paid: [(5_500, "2026-12-20")])
            ]))
        defer { observing.cancel() }

        model.changeAmount(to: try Amount(cents: 18_001))

        #expect(
            model.answer?.text(today: model.today).withPlainSpaces
                == "En la deuda del 22 nov caben S/ 180.00. Lo demás, anótalo como otro pago")
    }

    @Test("a failed save says so each time, and leaves with the next change")
    func triesAgain() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure)
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.pick(.transfer)

        #expect(await model.save() == false)
        #expect(await model.save() == false)
        #expect(model.answer?.text(today: model.today) == "No se guardó. Prueba otra vez")
        #expect(model.answersGiven == 2)
        model.changeNote(to: "Yape")
        #expect(model.answer == nil)
        loans.stopFailing()

        #expect(await model.save())
    }

    @Test("a Payment dated after today is refused until another day is picked")
    func refusesTomorrow() async throws {
        let (model, observing) = await openModel(
            fixture.makeRepository([
                try .fixture("concert", cents: 18_000, on: "2026-11-22", paid: [(5_500, "2026-12-29")])
            ]))
        defer { observing.cancel() }
        model.pick(.transfer)
        #expect(model.pickedDate == fixture.decemberNoon.now)

        #expect(await model.save() == false)
        #expect(model.answer?.text(today: model.today) == "Ese día aún no llega. Elige otro")
        model.pickDay(fixture.today)

        #expect(await model.save())
    }

    @Test("a second tap while it saves writes once, and meanwhile nothing can be changed")
    func savesOnce() async throws {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        let loans = fixture.makeRepository(try AnaLoans.both(), writeGate: gate)
        let (model, observing) = await openModel(loans)
        defer { observing.cancel() }
        model.pick(.transfer)

        let firstTap = Task { await model.save() }
        await model.wait { !$0.acceptsTaps }
        #expect(await model.save() == false)
        #expect(await model.delete() == nil)
        for value in EditedPaymentValue.allCases { try value.change(model) }
        model.forgetChanges()
        #expect(storedPayment(in: loans)?.method == .cash)
        opening.finish()

        #expect(await firstTap.value)
        #expect(!model.acceptsTaps)
        #expect(storedPayment(in: loans)?.method == .transfer)
        #expect(storedPayment(in: loans)?.amount.cents == 5_500)
    }

    @Test("a save cancelled half way is no failure, and the page takes taps again")
    func forgetsCancelledSave() async throws {
        let (model, observing) = await openModel(
            fixture.makeRepository(try AnaLoans.both(), writeFailure: .storageFailure))
        defer { observing.cancel() }
        model.pick(.transfer)

        let tap = Task { await model.save() }
        tap.cancel()

        #expect(await tap.value == false)
        #expect(model.answer == nil)
        #expect(model.canSave)
    }

    private func openModel(_ loans: InMemoryLoanRepository) async -> (EditPaymentModel, Task<Void, Never>) {
        let model = fixture.makeEditPaymentModel(loans: loans)
        return (model, await model.open())
    }

    private func storedPayment(in loans: InMemoryLoanRepository) -> Payment? {
        loans.stored.loan(LoanID("concert"))?.payment(PaymentID("concert-paid-1"))
    }
}
