import CoreDomain

enum Route: Hashable {
    case accounts
    case categories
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

    var isEditing: Bool {
        switch self {
        case .editCategory, .limit, .loan, .movement, .newCategory, .payment, .split: true
        case .accounts, .categories, .category, .person, .privacy, .restore, .search, .settings: false
        }
    }
}
