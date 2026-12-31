import CoreDomain

/// A screen that is pushed over a tab.
enum Route: Hashable {
    case accounts
    /// Its Spends in that Month. With no Category, the Uncategorized ones.
    case category(CoreDomain.Category?, Month)
    case movement(MovementID)
    case person(Person, LoanDirection)
    case privacy
    case settings

    /// Opening a page that edits ends "Deshacer". `docs/product/undo.md`, "What ends it".
    var isEditing: Bool {
        switch self {
        case .movement: true
        case .accounts, .category, .person, .privacy, .settings: false
        }
    }
}
