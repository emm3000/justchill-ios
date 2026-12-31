import CoreDomain
import CoreTesting
import Testing

@testable import FeatureTransaction

@Suite(.timeLimit(.minutes(1)))
struct AmountPadDayTests {
    private let fixture: AmountPadFixture

    init() throws {
        fixture = try AmountPadFixture()
    }

    @Test("the pad starts today")
    func startsToday() throws {
        #expect(try fixture.makeModel().day == Day(year: 2026, month: 12, day: 15))
    }

    @Test("yesterday is the day before today, across a Month too")
    func knowsYesterday() throws {
        let clock = try FixedClock("2026-09-01T17:00:00Z")

        #expect(try fixture.makeModel(clock: clock).today.previous == Day(year: 2026, month: 8, day: 31))
    }

    @Test("a picked day stays picked over midnight")
    func keepsPickedDay() async throws {
        // 31 August, 23:59 in Lima. In UTC it is already September.
        let clock = try MovableClock("2026-09-01T04:59:00Z")
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)
        model.pickDay(try Day(year: 2026, month: 8, day: 31))

        try clock.move(to: "2026-09-01T05:05:00Z")
        model.dayChanged()
        _ = await model.save(in: fixture.food.id)

        #expect(
            try movements.stored.map(\.occurredAt) == [
                OccurredAt(year: 2026, month: 8, day: 31, hour: 0, minute: 5, second: 0)
            ])
    }

    @Test("an untouched day is the day of the tap that saves")
    func takesDayOfTap() async throws {
        let clock = try MovableClock("2026-09-01T04:59:00Z")
        let movements = InMemoryMovementRepository()
        let model = fixture.makeModel(movements: movements, clock: clock)
        let observing = await model.open()
        defer { observing.cancel() }
        model.type(.five)

        try clock.move(to: "2026-09-01T05:05:00Z")
        _ = await model.save(in: fixture.food.id)

        #expect(
            try movements.stored.map(\.occurredAt) == [
                OccurredAt(year: 2026, month: 9, day: 1, hour: 0, minute: 5, second: 0)
            ])
    }

    @Test("a change of type keeps the day")
    func keepsDayOnTypeChange() throws {
        let model = fixture.makeModel()
        model.pickDay(try Day(year: 2026, month: 12, day: 1))

        model.change(to: .income)

        #expect(try model.day == Day(year: 2026, month: 12, day: 1))
    }
}
