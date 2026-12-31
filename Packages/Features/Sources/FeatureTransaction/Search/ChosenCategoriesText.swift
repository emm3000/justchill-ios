import CoreDomain

/// "Transporte" for one Category, "2 categorías" for more. Nil with none.
struct ChosenCategoriesText {
    let text: String

    init?(_ categories: [CoreDomain.Category]) {
        guard let first = categories.first else { return nil }
        text = categories.count == 1 ? first.name : "\(categories.count) categorías"
    }
}
