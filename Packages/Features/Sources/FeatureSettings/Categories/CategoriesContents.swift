import CoreDomain

/// What Categorías lists of one type.
struct CategoriesContents: Equatable {
    /// In the order of the list.
    let categories: [CountedCategory]
    /// The Movements of the row "Sin categoría". Nil when there is no such row.
    let uncategorized: Int?

    init(_ list: CategoryList, of type: CategoryType) {
        categories = list.categories.filter { $0.category.type == type }
        uncategorized = type == .spend && list.uncategorizedSpends > 0 ? list.uncategorizedSpends : nil
    }

    var hasRows: Bool {
        !categories.isEmpty || uncategorized != nil
    }
}
