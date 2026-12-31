import CoreDomain

public struct RestoredCopy: Equatable, Sendable {
    let madeOn: Day
    let landed: LedgerCounts
    let today: Day
}
