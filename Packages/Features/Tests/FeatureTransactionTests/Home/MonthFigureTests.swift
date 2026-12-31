import CoreDomain
import Testing

@testable import FeatureTransaction

struct MonthFigureTests {
    private let october: Day
    private let november: Month

    init() throws {
        october = try Day(year: 2026, month: 10, day: 1)
        november = try Month(year: 2026, month: 11)
    }

    @Test("the current Month's figure is labelled Gastaste")
    func labelsCurrentMonth() throws {
        #expect(try makeFigure(today: Day(year: 2026, month: 11, day: 30)).figure.title == "Gastaste")
    }

    @Test("a closed Month's figure is labelled with its name")
    func labelsClosedMonth() throws {
        #expect(try makeFigure(today: Day(year: 2026, month: 12, day: 1)).figure.title == "Gastaste en noviembre")
    }

    private func makeFigure(today: Day) -> MonthFigure {
        let ledger = LedgerSpan(first: october, last: october)
        return MonthFigure(
            answer: MonthAnswer(of: november, movements: [], ledger: ledger, limit: nil, today: today), month: november)
    }
}
