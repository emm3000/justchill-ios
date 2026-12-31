import CoreDomain
import Testing

@testable import FeatureTransaction

/// The words of a Month on Inicio that change once it is closed.
struct MonthTextsTests {
    private let october: Day
    private let november: Month

    init() throws {
        october = try Day(year: 2026, month: 10, day: 1)
        november = try Month(year: 2026, month: 11)
    }

    @Test("the current Month's figure is labelled Gastaste")
    func labelsCurrentMonth() throws {
        #expect(try makeFigure(today: Day(year: 2026, month: 11, day: 30)).label == "Gastaste")
    }

    @Test("a closed Month's figure is labelled with its name")
    func labelsClosedMonth() throws {
        #expect(try makeFigure(today: Day(year: 2026, month: 12, day: 1)).label == "Gastaste en noviembre")
    }

    @Test("with nothing in the current Month there is still time")
    func describesEmptyCurrentMonth() {
        let text = EmptyMonthText(november, isClosed: false)

        #expect(text.title == "Aún no hay nada en noviembre")
        #expect(text.detail == "Lo que anotes este mes aparecerá aquí, día por día.")
    }

    @Test("with nothing in a closed Month another one is suggested")
    func describesEmptyClosedMonth() {
        let text = EmptyMonthText(november, isClosed: true)

        #expect(text.title == "No anotaste nada en noviembre")
        #expect(text.detail == "Elige otro mes para ver tus gastos día por día.")
    }

    private func makeFigure(today: Day) -> MonthFigure {
        let ledger = LedgerSpan(first: october, last: october)
        return MonthFigure(
            answer: MonthAnswer(of: november, movements: [], ledger: ledger, today: today), month: november)
    }
}
