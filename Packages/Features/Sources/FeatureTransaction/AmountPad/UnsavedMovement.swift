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

    init(movementID: MovementID = .new, isAlreadyNoted: Bool = false) {
        self.movementID = movementID
        self.isAlreadyNoted = isAlreadyNoted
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
    }
}

extension MovementID {
    fileprivate static var new: MovementID {
        MovementID(UUID().uuidString)
    }
}
