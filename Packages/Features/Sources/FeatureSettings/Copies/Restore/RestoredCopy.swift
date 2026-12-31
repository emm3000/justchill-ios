import CoreDomain

/// What came back, for the app to say it over Inicio.
public struct RestoredCopy: Equatable, Sendable {
    /// The day the copy was made.
    let madeOn: Day
    let landed: LedgerCounts
    let today: Day
}
