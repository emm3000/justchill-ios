import CoreDomain

/// A screen that is pushed over a tab.
enum Route: Hashable {
    /// Its Spends in that Month. With no Category, the Uncategorized ones.
    case category(CoreDomain.Category?, Month)
    case movement(MovementID)
    case person(Person, LoanDirection)

    /// Opening a page that edits ends "Deshacer". `docs/product/undo.md`, "What ends it".
    var isEditing: Bool {
        switch self {
        case .movement: true
        case .category, .person: false
        }
    }
}
