import CoreDomain

/// A screen that is pushed over a tab.
enum Route: Hashable {
    case accounts
    case categories
    /// Its Spends in that Month. With no Category, the Uncategorized ones.
    case category(CoreDomain.Category?, Month)
    case editCategory(CategoryID)
    case limit
    case loan(LoanID)
    case movement(MovementID)
    case newCategory(CategoryType)
    case payment(PaymentID)
    case person(Person, LoanDirection)
    case privacy
    case restore
    case search
    case settings
    case split(MovementID)

    /// Opening a page that edits ends "Deshacer". `docs/product/undo.md`, "What ends it".
    var isEditing: Bool {
        switch self {
        case .editCategory, .limit, .loan, .movement, .newCategory, .payment, .split: true
        case .accounts, .categories, .category, .person, .privacy, .restore, .search, .settings: false
        }
    }
}
