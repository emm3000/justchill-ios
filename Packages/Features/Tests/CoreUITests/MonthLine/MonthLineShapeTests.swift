import CoreDomain
import Testing

@testable import CoreUI

/// Where "The month line" of `docs/product/home.md` is drawn.
struct MonthLineShapeTests {
    private let fixture: MonthLineFixture

    init() throws {
        fixture = try MonthLineFixture()
    }

    @Test("the days take the whole width, so day 15 of 30 is half way")
    func spreadsTheDays() throws {
        let shape = try shape([spend(100, day: 1, month: 11)], month: 11)

        #expect(shape.line.count == 31)
        #expect(shape.line[0] == MonthLineShape.Point(x: 0, y: 0))
        #expect(shape.line[15].x == 0.5)
        #expect(shape.dot == MonthLineShape.Point(x: 1, y: 1))
    }

    @Test("under the limit the limit is the top, and nothing is over it")
    func staysUnderTheLimit() throws {
        let shape = try shape([spend(45_000, day: 1)], limitCents: 180_000)

        #expect(shape.limitHeight == 1)
        #expect(shape.dot.y == 0.25)
        #expect(shape.partOverLimit.isEmpty)
    }

    @Test("over the limit the line changes where it crosses it, inside the day that did it")
    func crossesTheLimit() throws {
        let shape = try shape([spend(5_000, day: 1), spend(15_000, day: 2)], limitCents: 10_000)

        #expect(shape.limitHeight == 0.5)
        #expect(shape.line.last == shape.partOverLimit.first)
        #expect(shape.line.last?.y == 0.5)
        #expect(abs(try #require(shape.line.last).x - (1 + 1.0 / 3) / 31) < 0.000_001)
        #expect(shape.partOverLimit.last == shape.dot)
    }

    @Test("at exactly the limit there is no part over it")
    func reachesTheLimit() throws {
        let shape = try shape([spend(10_000, day: 1)], limitCents: 10_000)

        #expect(shape.partOverLimit.isEmpty)
        #expect(shape.dot.y == 1)
    }

    @Test("a closed Month that went over is one line of one colour")
    func keepsAClosedMonthWhole() throws {
        let shape = try shape([spend(20_000, day: 1, month: 11)], month: 11, limitCents: 10_000)

        #expect(shape.partOverLimit.isEmpty)
        #expect(shape.line.count == 31)
        #expect(shape.limitHeight == 0.5)
    }

    @Test("the Month before is drawn whole, also after today")
    func drawsTheMonthBefore() throws {
        let shape = try shape([spend(20_000, day: 28, month: 11), spend(10_000, day: 1)])

        #expect(shape.monthBefore.count == 31)
        #expect(shape.monthBefore.last?.y == 1)
        #expect(shape.dot.y == 0.5)
        #expect(shape.limitHeight == nil)
    }

    @Test("on the first day there is only the dot, half way up", arguments: [nil, 1_000] as [Int64?])
    func hasOnlyTheDot(limitCents: Int64?) throws {
        let shape = try shape([spend(1_200, day: 27)], limitCents: limitCents, first: fixture.today)

        #expect(shape.line.isEmpty)
        #expect(shape.partOverLimit.isEmpty)
        #expect(shape.dot.y == 0.5)
    }

    @Test("with nothing spent the line lies on the bottom")
    func liesOnTheBottom() throws {
        let shape = try shape([])

        #expect(shape.line.count == 28)
        #expect(shape.line.allSatisfy { $0.y == 0 })
    }

    @Test("with only a Spend dated after today the line lies on the bottom, under its limit")
    func liesOnTheBottomUnderTheLimit() throws {
        let shape = try shape([spend(10_000, day: 28)], limitCents: 180_000)

        #expect(shape.line.count == 28)
        #expect(shape.line.allSatisfy { $0.y == 0 })
        #expect(shape.dot.y == 0)
        #expect(shape.limitHeight == 1)
    }

    @Test("over a limit of zero, which only a Restore brings, the whole line is over it")
    func acceptsZero() throws {
        let shape = try shape([spend(100, day: 1)], limitCents: 0)

        #expect(shape.limitHeight == 0)
        #expect(shape.partOverLimit.first == MonthLineShape.Point(x: 0, y: 0))
    }

    private func spend(_ cents: Int64, day: Int, month: Int = 12) throws -> Movement {
        try fixture.makeSpend(cents: cents, month: month, day: day)
    }

    private func shape(
        _ movements: [Movement], month: Int = 12, limitCents: Int64? = nil, first: Day? = nil
    ) throws -> MonthLineShape {
        MonthLineShape(try fixture.makeText(movements, month: month, limitCents: limitCents, first: first).line)
    }
}
