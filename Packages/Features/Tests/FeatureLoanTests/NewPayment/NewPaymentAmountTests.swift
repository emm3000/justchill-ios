import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// What the pad of a Payment says of the Amount typed, with S/ 245.00 left. `docs/product/debts.md`,
/// "A Payment by Ana".
@Suite(.timeLimit(.minutes(1)))
struct NewPaymentAmountTests {
    private let fixture: LoanFixture

    init() throws {
        fixture = try LoanFixture()
    }

    @Test(
        "the line and the destinations follow the Amount, and the button works only when it can be saved",
        arguments: [
            ("", "¿Cuánto te pagó?", []), ("0", "¿Cuánto te pagó?", []), ("0.00", "¿Cuánto te pagó?", []),
            ("0.01", "Le faltarían S/ 244.99", ["Va a Entradas al concierto"]),
            ("125", "Le faltarían S/ 120.00", ["Va a Entradas al concierto"]),
            (
                "125.01", "Le faltarían S/ 119.99",
                ["S/ 125.00 a Entradas al concierto", "S/ 0.01 a Almuerzo de cumpleaños"]
            ),
            (
                "200", "Le faltarían S/ 45.00",
                ["S/ 125.00 a Entradas al concierto", "S/ 75.00 a Almuerzo de cumpleaños"]
            ),
            (
                "245", "Con esto queda al día",
                ["S/ 125.00 a Entradas al concierto", "S/ 120.00 a Almuerzo de cumpleaños"]
            ),
            ("245.01", "Es más de lo que te debe: S/ 245.00", []),
        ] as [(String, String, [String])])
    func answers(typed: String, line: String, destinations: [String]) async throws {
        let model = fixture.makeNewPaymentModel(loans: fixture.makeRepository(try AnaLoans.both()))
        let observing = await model.open()
        defer { observing.cancel() }

        model.type(typed)

        let loans = try #require(model.shownLoans)
        let lines = loans.destinationLines(of: model.typedAmount.amount, today: model.today)
        #expect(model.amountAnswer?.text(.lent).withPlainSpaces == line)
        #expect(lines.map(\.withPlainSpaces) == destinations)
        #expect(model.canSave == !destinations.isEmpty)
    }

    @Test(
        "each line has its words in each direction, and its tone",
        arguments: [
            (PaymentAnswer.nothingLeft, "Ya no te debe nada", "Ya no le debes nada", PadLine.Tone.normal),
            (.noAmount, "¿Cuánto te pagó?", "¿Cuánto le pagaste?", .quiet),
            (
                .aboveBalance(.largestStored), "Es más de lo que te debe: S/ 10,000,000,000.00",
                "Es más de lo que le debes: S/ 10,000,000,000.00", .failure
            ),
            (.settles, "Con esto queda al día", "Con esto quedas al día", .normal),
            (.leaves(.zero), "Le faltarían S/ 0.00", "Te faltarían S/ 0.00", .normal),
        ])
    func says(answer: PaymentAnswer, lent: String, borrowed: String, tone: PadLine.Tone) {
        #expect(answer.text(.lent).withPlainSpaces == lent)
        #expect(answer.text(.borrowed).withPlainSpaces == borrowed)
        #expect(answer.tone == tone)
    }

    @Test("only what stops the save is read aloud")
    func readsAloud() {
        #expect(PaymentAnswer.nothingLeft.isReadAloud)
        #expect(PaymentAnswer.aboveBalance(.zero).isReadAloud)
        #expect(!PaymentAnswer.noAmount.isReadAloud)
        #expect(!PaymentAnswer.settles.isReadAloud)
        #expect(!PaymentAnswer.leaves(.zero).isReadAloud)
    }

    @Test("\"Todo\" and \"La mitad\" fill in the Amount, and save nothing")
    func fillsIn() async throws {
        let loans = fixture.makeRepository(try AnaLoans.both())
        let model = fixture.makeNewPaymentModel(loans: loans)
        let observing = await model.open()
        defer { observing.cancel() }

        model.fillWithHalf()
        #expect(model.typedAmount.shown == "122.50")
        model.fillWithEverything()
        #expect(model.typedAmount.shown == "245")

        #expect(model.acceptsTaps)
        #expect(try loans.stored.loans == AnaLoans.both())
    }

    @Test("with nothing left nothing can be saved, and the shortcuts fill in nothing", arguments: [true, false])
    func stopsWithNothingLeft(hasPaidLoan: Bool) async throws {
        let paid = try LoanWithPayments.fixture("a", cents: 100, on: "2026-12-01", paid: [(100, "2026-12-02")])
        let model = fixture.makeNewPaymentModel(loans: fixture.makeRepository(hasPaidLoan ? [paid] : []))
        let observing = await model.open()
        defer { observing.cancel() }

        model.fillWithHalf()
        model.fillWithEverything()
        #expect(model.typedAmount == TypedAmount())
        model.type("1")

        #expect(model.amountAnswer == .nothingLeft)
        #expect(!model.canSave)
    }

    @Test("a debt with no note, and two with the same one, are told by their day")
    func namesDestinations() throws {
        let noNote = try LoanWithPayments.fixture("a", cents: 100, on: "2026-12-03")
        let first = try LoanWithPayments.fixture("b", cents: 100, note: "Almuerzo", on: "2026-12-04")
        let second = try LoanWithPayments.fixture("c", cents: 100, note: "Almuerzo", on: "2026-12-12")

        #expect(try lines([noNote], cents: 100) == ["Va a la deuda del 3 dic"])
        #expect(
            try lines([noNote, first, second], cents: 250) == [
                "S/ 1.00 a la deuda del 3 dic", "S/ 1.00 a Almuerzo del 4 dic", "S/ 0.50 a Almuerzo del 12 dic",
            ])
    }

    private func lines(_ loans: [LoanWithPayments], cents: Int64) throws -> [String] {
        let ana = try #require(LoanLedger(loans).loans(with: fixture.ana.key, .lent))
        return ana.destinationLines(of: try Amount(cents: cents), today: fixture.today).map(\.withPlainSpaces)
    }
}
