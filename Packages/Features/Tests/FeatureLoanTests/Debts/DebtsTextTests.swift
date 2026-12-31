import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// The totals and the rows of Deudas, with the worked examples in `docs/product/debts.md`.
struct DebtsTextTests {
    private let today: Day

    init() throws {
        today = try .fixture("2026-12-28")
    }

    @Test("with both directions open the big figure is what they owe, and the other goes under it, never subtracted")
    func totalsBothDirections() throws {
        let ledger = try LoanLedger(AnaLoans.both() + [luis(), rosa()])

        let totals = FigureText(totalsOf: ledger)

        #expect(totals.title == "Te deben")
        #expect(totals.money?.text == "S/\u{00A0}365.00")
        #expect(totals.detail == "Y tú debes S/\u{00A0}80.00")
        #expect(ledger.people(owing: .lent).map(\.person.name) == ["Ana Torres", "Luis"])
        #expect(ledger.people(owing: .borrowed).map(\.person.name) == ["Rosa"])
    }

    @Test("with only what they owe there is nothing under the figure")
    func totalsOnlyLent() throws {
        let totals = FigureText(totalsOf: LoanLedger(try AnaLoans.both()))

        #expect(totals.title == "Te deben")
        #expect(totals.money?.text == "S/\u{00A0}245.00")
        #expect(totals.detail == nil)
    }

    @Test("with only what the user owes that is the big figure")
    func totalsOnlyBorrowed() throws {
        let totals = FigureText(totalsOf: LoanLedger([try rosa()]))

        #expect(totals.title == "Debes")
        #expect(totals.money?.text == "S/\u{00A0}80.00")
        #expect(totals.detail == nil)
    }

    @Test("with every debt paid there is no figure")
    func totalsNothingOpen() throws {
        let paid = try LoanWithPayments.fixture("a", cents: 5_000, on: "2026-11-01", paid: [(5_000, "2026-11-05")])

        let totals = FigureText(totalsOf: LoanLedger([paid]))

        #expect(totals.title == "Cuentas claras")
        #expect(totals.money == nil)
        #expect(totals.detail == "Nadie te debe y no debes nada.")
    }

    @Test("one cent left is still open")
    func totalsOneCent() throws {
        let loan = try LoanWithPayments.fixture("a", cents: 5_000, on: "2026-11-01", paid: [(4_999, "2026-11-05")])

        #expect(FigureText(totalsOf: LoanLedger([loan])).money?.text == "S/\u{00A0}0.01")
    }

    @Test("an open row says since when, by its oldest debt with something left")
    func datesOpenRow() throws {
        let ana = try #require(LoanLedger(try AnaLoans.both()).people(owing: .lent).first)

        #expect(ana.dateLine(today: today) == "Desde el 22 de noviembre")
        #expect(ana.rowMoney?.text == "S/\u{00A0}245.00")
    }

    @Test("somebody paid in both directions is one row, the direction that finished last")
    func datesSettledRow() throws {
        func juan(lentPaidOn lentDay: String) throws -> [PersonLoans] {
            LoanLedger([
                try .fixture("a", person: "Juan", cents: 100, on: "2026-10-01", paid: [(100, lentDay)]),
                try .fixture("b", .borrowed, person: "Juan", cents: 100, on: "2026-10-01", paid: [(100, "2026-12-20")]),
            ]).settledPeople
        }

        #expect(
            try juan(lentPaidOn: "2026-11-05").map { $0.dateLine(today: today) } == [
                "Terminaste de pagarle el 20 de diciembre"
            ])
        #expect(
            try juan(lentPaidOn: "2026-12-20").map { $0.dateLine(today: today) } == [
                "Terminó de pagarte el 20 de diciembre"
            ])
        #expect(try juan(lentPaidOn: "2026-11-05").first?.rowMoney == nil)
    }

    @Test("paid with no Payment, which only a copy can bring, there is no line")
    func leavesUnknownDateOut() throws {
        let gift = try LoanWithPayments.fixture("a", cents: 100, totalDue: 0, on: "2026-10-01")

        let ana = try #require(LoanLedger([gift]).settledPeople.first)

        #expect(ana.dateLine(today: today) == nil)
        #expect(ana.spokenRow(today: today) == "Ana Torres")
    }

    @Test("an open row is spoken whole, with its direction in words")
    func speaksOpenRow() throws {
        let ledger = try LoanLedger(AnaLoans.both() + [rosa()])

        #expect(
            ledger.people(owing: .lent).first?.spokenRow(today: today)
                == "Ana Torres, Desde el 22 de noviembre, te debe S/\u{00A0}245.00")
        #expect(
            ledger.people(owing: .borrowed).first?.spokenRow(today: today)
                == "Rosa, Desde el 1 de diciembre, le debes S/\u{00A0}80.00")
    }

    @Test("a paid row is spoken with no Amount")
    func speaksPaidRow() throws {
        let paid = try LoanWithPayments.fixture("a", cents: 100, on: "2026-11-01", paid: [(100, "2026-12-20")])

        let ana = try #require(LoanLedger([paid]).settledPeople.first)

        #expect(ana.spokenRow(today: today) == "Ana Torres, Terminó de pagarte el 20 de diciembre")
    }

    private func luis() throws -> LoanWithPayments {
        try .fixture("luis", person: "Luis", cents: 12_000, on: "2026-12-02")
    }

    private func rosa() throws -> LoanWithPayments {
        try .fixture("rosa", .borrowed, person: "Rosa", cents: 8_000, on: "2026-12-01")
    }
}
