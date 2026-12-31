import CoreDomain

/// A screen that is pushed over a tab.
enum Route: Hashable {
    case movement(MovementID)
    case person(Person, LoanDirection)
}
