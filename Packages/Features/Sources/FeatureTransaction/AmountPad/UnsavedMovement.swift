import CoreDomain
import Foundation

struct UnsavedMovement: Equatable {
    private(set) var movementID: MovementID
    var type = MovementType.spend
    var typedAmount = TypedAmount()
    var pickedAccountID: AccountID?
    var pickedDay: Day?
    var noteText = ""
    private(set) var isAlreadyNoted: Bool
    private(set) var undoneOccurredAt: OccurredAt?

    init(movementID: MovementID = .new, isAlreadyNoted: Bool = false, undoneOccurredAt: OccurredAt? = nil) {
        self.movementID = movementID
        self.isAlreadyNoted = isAlreadyNoted
        self.undoneOccurredAt = undoneOccurredAt
    }

    init(undone movement: Movement) {
        // Its id is new, because the deleted row keeps the old one.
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
