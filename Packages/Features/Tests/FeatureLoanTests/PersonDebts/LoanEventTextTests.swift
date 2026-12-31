import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// The rows of "Lo que pasó" in `docs/product/debts.md`.
struct LoanEventTextTests {
    private let today: Day

    init() throws {
        today = try .fixture("2026-12-28")
    }

    @Test("the latest goes first, and a Payment names its debt when there are several")
    func listsAna() throws {
        let rows = try rows(AnaLoans.both())

        #expect(rows.map(\.title) == ["Te pagó", "Almuerzo de cumpleaños", "Entradas al concierto"])
        #expect(rows.map(\.secondLine) == ["Entradas al concierto · 20 dic", "12 dic", "22 nov"])
        #expect(rows.map(\.money.text) == ["\u{2212}S/\u{00A0}55.00", "S/\u{00A0}120.00", "S/\u{00A0}180.00"])
    }

    @Test("a Payment of the only debt has just its day")
    func leavesOnlyDebtOut() throws {
        #expect(try rows([AnaLoans.concert()]).first?.secondLine == "20 dic")
    }

    @Test("two debts with the same note add their day beside a Payment")
    func tellsSameNotesApart() throws {
        let first = try rows([
            .fixture("a", cents: 5_000, note: "Almuerzo", on: "2026-12-02", paid: [(1_000, "2026-12-20")]),
            .fixture("b", cents: 5_000, note: "Almuerzo", on: "2026-12-12"),
        ]).first

        #expect(first?.secondLine == "Almuerzo del 2 dic · 20 dic")
    }

    @Test("a debt with no note is named by its day beside a Payment")
    func namesDebtByDay() throws {
        let first = try rows([
            .fixture("a", cents: 5_000, on: "2025-12-31", paid: [(1_000, "2026-12-20")]), AnaLoans.lunch(),
        ]).first

        #expect(first?.secondLine == "Deuda del 31 dic 2025 · 20 dic")
    }

    @Test(
        "with no note the title says which way the money went",
        arguments: [(LoanDirection.lent, "Le prestaste", "Te pagó"), (.borrowed, "Te prestó", "Le pagaste")])
    func titlesWithoutNote(direction: LoanDirection, loan: String, payment: String) throws {
        let rows = try rows(
            [.fixture("a", direction, cents: 5_000, on: "2026-12-02", paid: [(1_000, "2026-12-20")])], direction)

        #expect(rows.map(\.title) == [payment, loan])
    }

    @Test("a debt with Interest shows its Total due and says so")
    func saysInterest() throws {
        let row = try rows([
            .fixture("a", cents: 20_000, interest: Interest(stored: 750), totalDue: 21_500, on: "2026-11-22")
        ]).first

        #expect(row?.secondLine == "22 nov · con interés")
        #expect(row?.money.text == "S/\u{00A0}215.00")
    }

    @Test("Interest that rounds to nothing is not said")
    func leavesZeroInterestOut() throws {
        let row = try rows([.fixture("a", cents: 1, interest: Interest(stored: 1_000), on: "2026-11-22")]).first

        #expect(row?.secondLine == "22 nov")
    }

    @Test(
        "a lent debt and a borrowed Payment went out, and the other two came in",
        arguments: [(LoanDirection.lent, [true, false]), (.borrowed, [false, true])])
    func marksWay(direction: LoanDirection, paymentThenLoan: [Bool]) throws {
        let rows = try rows(
            [.fixture("a", direction, cents: 5_000, on: "2026-12-02", paid: [(1_000, "2026-12-20")])], direction)

        #expect(rows.map(\.isMoneyIn) == paymentThenLoan)
    }

    @Test(
        "a debt titled by its note is spoken with its direction, and one without only with its Amount",
        arguments: [
            (LoanDirection.lent, "Pasajes", "Pasajes, 2 dic, le prestaste S/\u{00A0}80.00"),
            (.borrowed, "Pasajes", "Pasajes, 2 dic, te prestó S/\u{00A0}80.00"),
            (.lent, "", "Le prestaste, 2 dic, S/\u{00A0}80.00"),
        ])
    func speaksDebt(direction: LoanDirection, note: String, expected: String) throws {
        let row = try rows([.fixture("a", direction, cents: 8_000, note: note, on: "2026-12-02")], direction).first

        #expect(row?.spokenText == expected)
    }

    @Test("a Payment is spoken without the minus")
    func speaksPayment() throws {
        #expect(
            try rows(AnaLoans.both()).first?.spokenText == "Te pagó, Entradas al concierto, 20 dic, S/\u{00A0}55.00")
    }

    @Test("a tap says which page it opens")
    func hintsPage() throws {
        #expect(try rows([AnaLoans.concert()]).map(\.hint) == ["Ver el pago", "Ver la deuda"])
    }

    private func rows(
        _ stored: [LoanWithPayments], _ direction: LoanDirection = .lent
    ) throws -> [LoanEventText] {
        let loans = try #require(LoanLedger(stored).loans(with: PersonKey("Ana Torres"), direction))
        return loans.events.map { LoanEventText($0, among: loans, today: today) }
    }
}
