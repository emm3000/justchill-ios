import CoreDomain
import Foundation

/// What the open pad holds, until a save ends well or the pad is closed.
struct UnsavedMovement: Equatable {
    /// It stays while the pad is open, so that a save tried again never writes a second Movement. It changes only
    /// with the first new Amount after "Ya lo habías anotado": from then on the pad holds another Movement.
    private(set) var movementID: MovementID
    var type = MovementType.spend
    var typedAmount = TypedAmount()
    var pickedAccountID: AccountID?
    /// Nil until a day is picked, so an untouched one is the day of the tap that saves.
    var pickedDay: Day?
    /// As typed: the spaces at its ends stay until the note is closed.
    var noteText = ""
    /// The person was told "Ya lo habías anotado", which stands until the Amount changes.
    private(set) var isAlreadyNoted: Bool
    /// When the Movement that "Deshacer" took back had occurred: this pad keeps its hour. Nil on any other pad.
    private(set) var undoneOccurredAt: OccurredAt?

    init(movementID: MovementID = .new, isAlreadyNoted: Bool = false, undoneOccurredAt: OccurredAt? = nil) {
        self.movementID = movementID
        self.isAlreadyNoted = isAlreadyNoted
        self.undoneOccurredAt = undoneOccurredAt
    }

    /// What the pad opens with after "Deshacer" took back `movement`: all of it but the Category, which is the
    /// question. Its id is new, because the deleted row keeps the old one. `docs/product/undo.md`.
    init(undone movement: Movement) {
        self.init(undoneOccurredAt: movement.occurredAt)
        type = movement.type
        typedAmount = TypedAmount(movement.amount)
        pickedAccountID = movement.accountID
        pickedDay = Day(movement.occurredAt)
        noteText = movement.description
    }

    mutating func markAlreadyNoted() {
        isAlreadyNoted = true
    }

    /// Another Amount corrects the same Movement, unless the person was told that it is already noted.
    mutating func edit(_ change: (inout TypedAmount) -> Void) {
        let amountBefore = typedAmount.amount
        change(&typedAmount)
        guard isAlreadyNoted, typedAmount.amount != amountBefore else { return }
        movementID = .new
        isAlreadyNoted = false
        undoneOccurredAt = nil
    }
}

extension MovementID {
    fileprivate static var new: MovementID {
        MovementID(UUID().uuidString)
    }
}
