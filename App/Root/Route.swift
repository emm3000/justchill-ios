import CoreDomain

/// A screen that is pushed over a tab.
enum Route: Hashable {
    case movement(MovementID)
    case person(Person, LoanDirection)

    /// Opening a page that edits ends "Deshacer". `docs/product/undo.md`, "What ends it".
    var isEditing: Bool {
        switch self {
        case .movement: true
        case .person: false
        }
    }
}
