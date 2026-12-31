import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureLoan

/// What is left at the top of the page of a Person, and the row of the other direction, in `docs/product/debts.md`.
struct PersonFigureTests {
    private let today: Day

    init() throws {
        today = try .fixture("2026-12-28")
    }

    @Test("with something paid the line says how much, of how much")
    func saysProgress() throws {
        let figure = try figure(.lent, AnaLoans.both())

        #expect(figure.title == "Te debe")
        #expect(figure.money?.text == "S/\u{00A0}245.00")
        #expect(figure.detail == "Ya te dio S/\u{00A0}55.00 de S/\u{00A0}300.00")
    }

    @Test("what the user owes has its own words")
    func saysProgressBorrowed() throws {
        let figure = try figure(
            .borrowed, [.fixture("a", .borrowed, cents: 8_000, on: "2026-12-01", paid: [(3_000, "2026-12-10")])])

        #expect(figure.title == "Le debes")
        #expect(figure.money?.text == "S/\u{00A0}50.00")
        #expect(figure.detail == "Ya le diste S/\u{00A0}30.00 de S/\u{00A0}80.00")
    }

    @Test("with nothing paid the line says since when")
    func saysSinceWhen() throws {
        #expect(try figure(.lent, [AnaLoans.lunch()]).detail == "Desde el 12 de diciembre")
    }

    @Test(
        "an older debt paid whole counts only when it ended after the day of the open one",
        arguments: [
            ("2026-11-09", "Desde el 12 de diciembre"), ("2026-12-12", "Desde el 12 de diciembre"),
            ("2026-12-13", "Ya te dio S/\u{00A0}80.00 de S/\u{00A0}200.00"),
        ])
    func countsWhatIsPaid(paidOn: String, expected: String) throws {
        let older = try LoanWithPayments.fixture("a", cents: 8_000, on: "2026-11-01", paid: [(8_000, paidOn)])

        #expect(try figure(.lent, [older, AnaLoans.lunch()]).detail == expected)
    }

    @Test(
        "a paid direction says when it ended and how much it was",
        arguments: [
            (LoanDirection.lent, "2026-12-20", "Terminó de pagarte", "El 20 de diciembre."),
            (.borrowed, "2026-12-27", "Terminaste de pagarle", "Ayer."),
        ])
    func saysPaid(direction: LoanDirection, paidOn: String, title: String, day: String) throws {
        let figure = try figure(
            direction, [.fixture("a", direction, cents: 15_000, on: "2026-11-01", paid: [(15_000, paidOn)])])

        #expect(figure == FigureText(title: title, money: nil, detail: "\(day) Fueron S/\u{00A0}150.00 en total."))
    }

    @Test("with more paid than due, from a copy, it is paid, and the total is what was due")
    func saysOverpaid() throws {
        let figure = try figure(.lent, [.fixture("a", cents: 1_000, on: "2026-11-01", paid: [(1_001, "2026-12-20")])])

        #expect(figure.title == "Terminó de pagarte")
        #expect(figure.detail == "El 20 de diciembre. Fueron S/\u{00A0}10.00 en total.")
    }

    @Test("paid with no Payment there is nothing under it")
    func leavesUnknownDateOut() throws {
        let figure = try figure(.lent, [.fixture("a", cents: 100, totalDue: 0, on: "2026-11-01")])

        #expect(figure == FigureText(title: "Terminó de pagarte", money: nil, detail: nil))
    }

    @Test(
        "with no debt left in a direction it says so",
        arguments: [(LoanDirection.lent, "No te debe nada"), (.borrowed, "No le debes nada")])
    func saysNothingLeft(direction: LoanDirection, title: String) {
        #expect(
            FigureText(of: nil, in: direction, today: today)
                == FigureText(title: title, money: nil, detail: "Ya no hay deudas anotadas aquí."))
    }

    @Test(
        "the row of an open direction says also only when this one is open too",
        arguments: [
            (LoanDirection.borrowed, true, "También le debes"), (.lent, true, "También te debe"),
            (.borrowed, false, "Le debes"), (.lent, false, "Te debe"),
        ])
    func titlesOpenOther(direction: LoanDirection, isShownOpen: Bool, title: String) throws {
        let other = try loans(direction, [.fixture("a", direction, cents: 4_000, on: "2026-12-14")])

        let text = OtherDirectionText(other, isShownOpen: isShownOpen, today: today)

        #expect(text.title == title)
        #expect(text.line == "Desde el 14 de diciembre")
        #expect(text.money?.text == "S/\u{00A0}40.00")
        #expect(text.spokenText == "\(title), Desde el 14 de diciembre, S/\u{00A0}40.00")
    }

    @Test(
        "the row of a paid direction has no Amount",
        arguments: [
            (LoanDirection.borrowed, "Lo que le debías", "Terminaste de pagarle el 3 de noviembre"),
            (.lent, "Lo que te debía", "Terminó de pagarte el 3 de noviembre"),
        ])
    func titlesPaidOther(direction: LoanDirection, title: String, line: String) throws {
        let other = try loans(
            direction, [.fixture("a", direction, cents: 4_000, on: "2026-10-14", paid: [(4_000, "2026-11-03")])])

        let text = OtherDirectionText(other, isShownOpen: true, today: today)

        #expect(text.title == title)
        #expect(text.line == line)
        #expect(text.money == nil)
        #expect(text.spokenText == "\(title), \(line)")
    }

    private func figure(_ direction: LoanDirection, _ stored: [LoanWithPayments]) throws -> FigureText {
        FigureText(of: try loans(direction, stored), in: direction, today: today)
    }

    private func loans(_ direction: LoanDirection, _ stored: [LoanWithPayments]) throws -> PersonLoans {
        try #require(LoanLedger(stored).loans(with: PersonKey("Ana Torres"), direction))
    }
}
