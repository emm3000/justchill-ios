import CoreDomain
import CoreTesting
import CoreUI
import Testing

@testable import FeatureTransaction

/// The rows with a limit of "The answer in every case" in `docs/product/home.md`, as they are written.
@Suite(.timeLimit(.minutes(1)))
struct MonthLimitTextTests {
    private let fixture: HomeFixture

    init() throws {
        fixture = try HomeFixture()
    }

    @Test("under the limit it says what is left, and how much for each day")
    func saysWhatIsLeft() async throws {
        let figure = try await figure(spent: 115_750, onDay: 1)

        #expect(figure == ["Te quedan", "S/ 642.50", "S/ 128.50 por día hasta el 31"])
    }

    @Test("over the limit it says by how much, with no sign, and asks for attention")
    func saysWhatWentOver() async throws {
        let model = try await loadedModel(spent: 188_640, onDay: 1)

        #expect(try written(model) == ["Te pasaste", "S/ 86.40", "Gastaste S/ 1,886.40 de S/ 1,800"])
        #expect(try makeFigure(model).needsAttention)
    }

    @Test("at exactly the limit nothing is left, and it asks for no attention")
    func saysNothingIsLeft() async throws {
        let model = try await loadedModel(spent: 180_000, onDay: 1)

        #expect(try written(model) == ["Te quedan", "S/ 0.00", "Gastaste S/ 1,800.00 de S/ 1,800"])
        #expect(try !makeFigure(model).needsAttention)
    }

    @Test("with every Movement dated today it counts from there")
    func countsSinceToday() async throws {
        let figure = try await figure(spent: 1_200, onDay: 27, isOld: false)

        #expect(figure == ["Te quedan", "S/ 1,788.00", "Contando desde el 27 de diciembre"])
    }

    @Test("on the last day of the Month what is left is for today")
    func saysItIsForToday() async throws {
        let figure = try await figure(spent: 170_000, onDay: 1, now: "2026-12-31T17:00:00Z")

        #expect(figure == ["Te quedan", "S/ 100.00", "Para hoy, el último día del mes"])
    }

    @Test("each day of a shorter Month goes up to its own last one")
    func namesTheLastDay() async throws {
        let figure = try await figure(spent: 0, onDay: 1, now: "2027-02-10T17:00:00Z")

        #expect(figure[2] == "S/ 94.73 por día hasta el 28")
    }

    @Test(
        "a closed Month says what was spent, against the limit it had",
        arguments: [
            (180_000, "S/ 210.00 menos que tu límite de S/ 1,800"), (150_000, "S/ 90.00 más que tu límite de S/ 1,500"),
            (159_000, "Lo mismo que tu límite de S/ 1,590"), (180_050, "S/ 210.50 menos que tu límite de S/ 1,800"),
        ] as [(Int64, String)])
    func comparesAClosedMonth(limit: Int64, sentence: String) async throws {
        let movements = fixture.makeRepository(
            try fixture.makeMovement(cents: 1_000, month: 1, day: 1),
            try fixture.makeMovement(cents: 159_000, month: 11, day: 27),
            limitChanges: [
                try fixture.makeLimit(cents: limit, month: 11), try fixture.makeLimit(cents: 200_000, month: 12),
            ])
        let model = fixture.makeModel(movements: movements)
        model.show(try Month(year: 2026, month: 11))
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }

        #expect(try written(model) == ["Gastaste en noviembre", "S/ 1,590.00", sentence])
        #expect(try !makeFigure(model).needsAttention)
    }

    @Test("a limit set while Inicio is on screen changes the answer")
    func followsTheLimit() async throws {
        let movements = fixture.makeRepository(try fixture.makeMovement(cents: 115_750, month: 12, day: 1))
        let model = fixture.makeModel(movements: movements)
        let reading = model.readLikeTheScreen()
        defer { reading.cancel() }
        await model.wait { $0.ledger != nil }
        #expect(try written(model)[0] == "Gastaste")

        movements.changeElsewhere([try fixture.makeLimit(cents: 50_000, month: 12)])
        await model.wait { $0.answer?.leftToSpend != nil }

        #expect(try written(model)[..<2] == ["Te pasaste", "S/ 657.50"])
    }

    private func figure(
        spent: Int64, onDay day: Int, isOld: Bool = true, now: String = "2026-12-27T17:00:00Z"
    ) async throws -> [String] {
        try written(try await loadedModel(spent: spent, onDay: day, isOld: isOld, now: now))
    }

    /// An old ledger has another Movement, of the start of the year before.
    private func loadedModel(
        spent: Int64, onDay day: Int, isOld: Bool = true, now: String = "2026-12-27T17:00:00Z"
    ) async throws -> HomeModel {
        let clock = try FixedClock(now)
        let month = Day(clock.now, in: fixture.lima).month
        let movements = fixture.makeRepository(
            try fixture.makeMovement(cents: spent, year: month.year, month: month.number, day: day),
            limitChanges: [try fixture.makeLimit(cents: 180_000, month: 11)])
        if isOld { try await movements.add(try fixture.makeMovement(cents: 1_000, year: 2025, month: 1, day: 1)) }
        let model = fixture.makeModel(movements: movements, clock: clock)
        let reading = model.readLikeTheScreen()
        await model.wait { $0.ledger != nil }
        reading.cancel()
        return model
    }

    private func makeFigure(_ model: HomeModel) throws -> FigureText {
        MonthFigure(answer: try #require(model.answer), month: model.month).figure
    }

    /// The title, the money and the sentence, with a usual space after the symbol.
    private func written(_ model: HomeModel) throws -> [String] {
        let figure = try makeFigure(model)
        return [figure.title, figure.money?.text ?? "", figure.detail ?? ""]
            .map { $0.replacing("\u{00A0}", with: " ") }
    }
}
