import Foundation

public struct LoanChanges: Hashable, Sendable {
    public var person: Person?
    public var principal: Amount?
    public var interest: Interest?
    public var note: Note?
    public var day: Day?

    public init(
        person: Person? = nil,
        principal: Amount? = nil,
        interest: Interest? = nil,
        note: Note? = nil,
        day: Day? = nil
    ) {
        self.person = person
        self.principal = principal
        self.interest = interest
        self.note = note
        self.day = day
    }

    public var isEmpty: Bool {
        self == LoanChanges()
    }

    public func differing(from stored: Loan) -> LoanChanges {
        var difference = self
        if person == stored.person { difference.person = nil }
        if principal == stored.principal { difference.principal = nil }
        if interest == stored.interest { difference.interest = nil }
        if note?.text == stored.note.trimmingCharacters(in: .whitespacesAndNewlines) { difference.note = nil }
        if day == Day(stored.lentAt) { difference.day = nil }
        return difference
    }
}
