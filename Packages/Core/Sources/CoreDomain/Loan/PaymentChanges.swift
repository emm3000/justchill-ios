import Foundation

/// What a person changed on the page of a Payment. Nil is a value left as it is stored.
public struct PaymentChanges: Hashable, Sendable {
    public var amount: Amount?
    public var method: PaymentMethod?
    public var note: Note?
    public var day: Day?

    public init(amount: Amount? = nil, method: PaymentMethod? = nil, note: Note? = nil, day: Day? = nil) {
        self.amount = amount
        self.method = method
        self.note = note
        self.day = day
    }

    public var isEmpty: Bool {
        self == PaymentChanges()
    }

    /// Without the values that `stored` already has: those are no change.
    public func differing(from stored: Payment) -> PaymentChanges {
        var difference = self
        if amount == stored.amount { difference.amount = nil }
        if method == stored.method { difference.method = nil }
        // A note loses the spaces at its ends when it is closed, and a stored one can have them.
        if note?.text == stored.note.trimmingCharacters(in: .whitespacesAndNewlines) { difference.note = nil }
        if day == Day(stored.paidAt) { difference.day = nil }
        return difference
    }
}
