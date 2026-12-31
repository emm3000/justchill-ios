import CoreDomain
import Testing

@testable import FeatureTransaction

/// The lines under the answer in `docs/product/home.md`. Today is 27 December 2026.
struct MonthTotalTests {
    private let fixture: HomeFixture

    init() throws {
        fixture = try HomeFixture()
    }

    @Test("with no limit and no Income there is no line")
    func hasNoLines() throws {
        #expect(try totals(spent: 115_750).isEmpty)
    }

    @Test("with no limit and an Income it says what came in and the difference")
    func saysTheDifference() throws {
        #expect(
            try totals(spent: 115_750, income: 250_000) == ["Entró +S/ 2,500.00", "Diferencia +S/ 1,342.50"])
    }

    @Test("with a limit it says what was spent, also when it went over", arguments: [180_000, 100_000] as [Int64])
    func saysTheSpend(limitCents: Int64) throws {
        #expect(try totals(spent: 115_750, limitCents: limitCents) == ["Gastaste S/ 1,157.50"])
    }

    @Test("with a limit and an Income it says both, and never the difference")
    func saysBoth() throws {
        #expect(
            try totals(spent: 115_750, income: 250_000, limitCents: 180_000)
                == ["Gastaste S/ 1,157.50", "Entró +S/ 2,500.00"])
    }

    @Test("a closed Month with a limit has the lines of one with none")
    func ignoresTheLimitOfAClosedMonth() throws {
        #expect(
            try totals(spent: 115_750, income: 250_000, limitCents: 180_000, month: 11)
                == ["Entró +S/ 2,500.00", "Diferencia +S/ 1,342.50"])
    }

    /// Each line as it is written, with a usual space after the symbol.
    private func totals(
        spent: Int64, income: Int64? = nil, limitCents: Int64? = nil, month: Int = 12
    ) throws -> [String] {
        var movements = [try fixture.makeMovement(cents: spent, month: month, day: 1)]
        if let income { movements.append(try fixture.makeMovement(.income, cents: income, month: month, day: 2)) }
        let ledger = MonthLedger(
            month: try Month(year: 2026, month: month),
            listed: movements.map { ListedMovement(movement: $0, category: nil, account: fixture.cashAccount) },
            movementsOfMonthBefore: [],
            span: LedgerSpan(
                first: try Day(year: 2025, month: 1, day: 1), last: try Day(year: 2026, month: 12, day: 1)),
            limitChanges: try limitCents.map { [try fixture.makeLimit(cents: $0, month: 11)] } ?? []
        )
        let answer = try #require(ledger.answer(on: Day(year: 2026, month: 12, day: 27)))
        return answer.totals.map { "\($0.name) \($0.money.text)".replacing("\u{00A0}", with: " ") }
    }
}
