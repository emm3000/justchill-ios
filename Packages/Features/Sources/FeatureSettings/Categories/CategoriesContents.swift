import CoreDomain

struct CategoriesContents: Equatable {
    let categories: [CountedCategory]
    let uncategorized: Int?

    init(_ list: CategoryList, of type: CategoryType) {
        categories = list.categories.filter { $0.category.type == type }
        uncategorized = type == .spend && list.uncategorizedSpends > 0 ? list.uncategorizedSpends : nil
    }

    var hasRows: Bool {
        !categories.isEmpty || uncategorized != nil
    }
}
