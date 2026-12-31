import CoreDomain

struct CategoryRow: Decodable {
    private enum CodingKeys: String, CodingKey {
        case categoryID = "categoryId"
        case name
        case icon
        case color
        case type = "categoryType"
    }

    let categoryID: String
    let name: String
    let icon: String
    let color: String
    let type: String
}

extension LedgerCategory {
    init?(_ row: CategoryRow) {
        guard let type = CategoryType(rawValue: row.type) else { return nil }
        self.init(
            id: CategoryID(row.categoryID), name: row.name, iconID: row.icon, colorID: row.color, type: type)
    }
}
