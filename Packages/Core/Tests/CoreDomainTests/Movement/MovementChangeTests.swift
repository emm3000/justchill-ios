import CoreDomain
import Testing

/// The Movement of `docs/product/edit-movement.md`. Today is 28 December 2026.
struct MovementChangeTests {
    private let today: Day
    private let lunch: Movement

    init() throws {
        today = try Day(year: 2026, month: 12, day: 28)
        lunch = try Self.makeLunch()
    }

    @Test("a value that is already stored is no change")
    func dropsStoredValues() throws {
        var change = MovementChange()
        change.amount = try Amount(cents: 1_800)
        change.filing = MovementChange.Filing(type: .spend, categoryID: CategoryID("food"))
        change.accountID = AccountID("yape")
        change.day = try Day(year: 2026, month: 12, day: 27)
        change.note = Note("Almuerzo")

        #expect(change.differing(from: lunch).isEmpty)
    }

    @Test("a value that is not the stored one is a change")
    func keepsOtherValues() throws {
        var change = MovementChange()
        change.amount = try Amount(cents: 2_500)
        change.filing = MovementChange.Filing(type: .spend, categoryID: nil)
        change.accountID = AccountID("cash")
        change.day = try Day(year: 2026, month: 11, day: 22)
        change.note = Note("Cena")

        #expect(change.differing(from: lunch) == change)
    }

    @Test("the same note without the spaces at its ends is no change")
    func ignoresSpacesOfStoredNote() throws {
        var change = MovementChange()
        change.note = Note("Almuerzo")

        #expect(change.differing(from: try Self.makeLunch(note: "  Almuerzo ")).isEmpty)
    }

    @Test("another day keeps the hour, to the second")
    func keepsHour() throws {
        var change = MovementChange()
        change.day = try Day(year: 2026, month: 11, day: 22)

        let saved = try Movement(saving: change, over: lunch, today: today)

        #expect(
            try saved.occurredAt == OccurredAt(year: 2026, month: 11, day: 22, hour: 13, minute: 45, second: 10))
    }

    @Test("a Category of the other type changes the type with it")
    func changesTypeWithCategory() throws {
        var change = MovementChange()
        change.filing = MovementChange.Filing(type: .income, categoryID: CategoryID("salary"))

        let saved = try Movement(saving: change, over: lunch, today: today)

        #expect(saved.type == .income)
        #expect(saved.categoryID == CategoryID("salary"))
    }

    @Test("a save writes only what was changed")
    func keepsUntouchedValues() throws {
        var change = MovementChange()
        change.amount = try Amount(cents: 2_500)

        let saved = try Movement(saving: change, over: try Self.makeLunch(note: " Cena "), today: today)

        #expect(try saved == Self.makeLunch(cents: 2_500, note: " Cena "))
    }

    @Test("a Movement dated after today refuses any other change")
    func refusesFutureMovement() throws {
        let tomorrow = try Self.makeLunch(day: 29)
        var change = MovementChange()
        change.note = Note("Cena")

        #expect(throws: DomainError.occurredAfterToday) {
            try Movement(saving: change, over: tomorrow, today: today)
        }
    }

    @Test("a Movement dated after today is saved once its day is today")
    func savesFutureMovementOnToday() throws {
        var change = MovementChange()
        change.note = Note("Cena")
        change.day = today

        let saved = try Movement(saving: change, over: try Self.makeLunch(day: 29), today: today)

        #expect(try saved == Self.makeLunch(day: 28, note: "Cena"))
    }

    @Test("a zero Amount is refused")
    func refusesZero() {
        var change = MovementChange()
        change.amount = .zero

        #expect(throws: DomainError.zeroAmount) {
            try Movement(saving: change, over: lunch, today: today)
        }
    }

    private static func makeLunch(cents: Int64 = 1_800, day: Int = 27, note: String = "Almuerzo") throws -> Movement {
        Movement(
            id: MovementID("lunch"),
            type: .spend,
            amount: try Amount(cents: cents),
            description: note,
            occurredAt: try OccurredAt(year: 2026, month: 12, day: day, hour: 13, minute: 45, second: 10),
            accountID: AccountID("yape"),
            categoryID: CategoryID("food")
        )
    }
}
