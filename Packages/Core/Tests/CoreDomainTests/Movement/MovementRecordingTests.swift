import CoreDomain
import CoreTesting
import Foundation
import Testing

struct MovementRecordingTests {
    private let lima: TimeZone
    /// 31 Aug 2026, 23:30 in Lima, and already September in UTC.
    private let lastNightOfAugust: Date
    /// 1 Sep 2026, 00:05 in Lima.
    private let justAfterMidnight: Date

    init() throws {
        lima = try TimeZone.fixture("America/Lima")
        lastNightOfAugust = try FixedClock("2026-09-01T04:30:00Z").now
        justAfterMidnight = try FixedClock("2026-09-01T05:05:09Z").now
    }

    @Test("a movement keeps what the draft collected")
    func keepsDraft() throws {
        let draft = try makeDraft(cents: 1_800, note: "Menú con Ana")

        let movement = try Movement(recording: draft, now: lastNightOfAugust, in: lima)

        #expect(movement.id == MovementID("lunch"))
        #expect(movement.type == .spend)
        #expect(movement.amount == draft.amount)
        #expect(movement.accountID == AccountID("cash"))
        #expect(movement.categoryID == CategoryID("food"))
        #expect(movement.description == "Menú con Ana")
    }

    @Test("an untouched day is the day of the tap that saves, not the day the pad was opened")
    func takesDayOfSave() throws {
        let openedOn31AugustWithNoDayPicked = try makeDraft(cents: 1_800)

        let movement = try Movement(recording: openedOn31AugustWithNoDayPicked, now: justAfterMidnight, in: lima)

        #expect(
            try movement.occurredAt == OccurredAt(year: 2026, month: 9, day: 1, hour: 0, minute: 5, second: 9))
    }

    @Test("a picked day stays over midnight, at the time of the tap")
    func keepsPickedDay() throws {
        let draft = try makeDraft(cents: 1_800, day: Day(year: 2026, month: 8, day: 31))

        let movement = try Movement(recording: draft, now: justAfterMidnight, in: lima)

        #expect(
            try movement.occurredAt == OccurredAt(year: 2026, month: 8, day: 31, hour: 0, minute: 5, second: 9))
    }

    @Test("a zero Amount is refused")
    func refusesZero() throws {
        let draft = try makeDraft(cents: 0)

        #expect(throws: DomainError.zeroAmount) {
            try Movement(recording: draft, now: lastNightOfAugust, in: lima)
        }
    }

    @Test("a day after today is refused, though UTC is already there")
    func refusesTomorrow() throws {
        let draft = try makeDraft(cents: 500, day: Day(year: 2026, month: 9, day: 1))

        #expect(throws: DomainError.occurredAfterToday) {
            try Movement(recording: draft, now: lastNightOfAugust, in: lima)
        }
    }

    @Test("the pad that \"Deshacer\" brought back keeps the hour it had, also with another day picked")
    func keepsUndoneHour() throws {
        let undone = try OccurredAt(year: 2026, month: 8, day: 31, hour: 13, minute: 45, second: 10)
        let draft = try makeDraft(
            cents: 1_800, day: Day(year: 2026, month: 8, day: 30), undoneOccurredAt: undone)

        let movement = try Movement(recording: draft, now: justAfterMidnight, in: lima)

        #expect(
            try movement.occurredAt == OccurredAt(year: 2026, month: 8, day: 30, hour: 13, minute: 45, second: 10))
    }

    private func makeDraft(
        cents: Int64, note: String = "", day: Day? = nil, undoneOccurredAt: OccurredAt? = nil
    ) throws -> MovementDraft {
        MovementDraft(
            id: MovementID("lunch"),
            type: .spend,
            amount: try Amount(cents: cents),
            accountID: AccountID("cash"),
            categoryID: CategoryID("food"),
            note: try #require(Note(note)),
            day: day,
            undoneOccurredAt: undoneOccurredAt
        )
    }
}
