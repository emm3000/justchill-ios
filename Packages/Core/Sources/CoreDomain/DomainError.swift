public enum DomainError: Error, Equatable, Sendable {
    case negativeAmount(cents: Int64)
    case zeroAmount
    case occurredAfterToday
    /// The Movement was saved before, and it was changed or deleted since.
    case alreadyNoted
    /// The Movement is not stored, or it was deleted.
    case movementNotFound
    case impossibleOccurredAt
    case impossibleMonth(year: Int, month: Int)
    case blankPersonName
    case personIsUser
    case interestOutOfRange
    case totalDueBelowPaid
    case paymentAboveRemaining
    case changedSinceShown
    case storageFailure
    case snapshotRefused(SnapshotRefusal)
}
