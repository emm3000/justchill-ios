import CoreDomain
import Foundation

/// What the open pad holds: a Movement being typed, which no save has written yet.
struct UnsavedMovement: Equatable {
    /// One for the whole pad, so that a save tried again never writes a second Movement.
    let movementID: MovementID
    var type = MovementType.spend
    var typedAmount = TypedAmount()
    var pickedAccountID: AccountID?
    /// Nil until a day is picked, so an untouched one is the day of the tap that saves.
    var pickedDay: Day?
    /// As typed: the spaces at its ends stay until the note is closed.
    var noteText = ""

    init(movementID: MovementID = MovementID(UUID().uuidString)) {
        self.movementID = movementID
    }
}
