import CoreDomain
import Foundation
import GRDB

struct CategoryRecord: Codable, FetchableRecord, PersistableRecord {
    enum CodingKeys: String, CodingKey {
        case categoryID = "categoryId"
        case name
        case iconID = "icon"
        case colorID = "color"
        case type = "categoryType"
        case isDefault
        case createdAt
        case updatedAt
    }

    static let databaseTableName = "categories"
    static let categoryID = Column(CodingKeys.categoryID)
    static let name = Column(CodingKeys.name)
    static let iconID = Column(CodingKeys.iconID)
    static let colorID = Column(CodingKeys.colorID)
    static let type = Column(CodingKeys.type)
    static let createdAt = Column(CodingKeys.createdAt)
    static let updatedAt = Column(CodingKeys.updatedAt)

    let categoryID: String
    let name: String
    let iconID: String
    let colorID: String
    let type: String
    let isDefault: Bool
    let createdAt: Int64
    let updatedAt: Int64
}

extension CategoryRecord {
    /// A Category that a person creates or a Restore brings. Only the migration writes `isDefault`.
    init(_ category: CoreDomain.Category, writtenAt epochMilliseconds: Int64) {
        categoryID = category.id.rawValue
        name = category.name
        iconID = category.iconID
        colorID = category.colorID
        type = category.type.rawValue
        isDefault = false
        createdAt = epochMilliseconds
        updatedAt = epochMilliseconds
    }

    static func live(_ id: CategoryID) -> QueryInterfaceRequest<CategoryRecord> {
        live().filter(categoryID == id.rawValue)
    }
}

extension CoreDomain.Category {
    init(_ record: CategoryRecord) throws(DomainError) {
        guard let type = CategoryType(rawValue: record.type) else { throw DomainError.storageFailure }
        self.init(
            id: CategoryID(record.categoryID), name: record.name, iconID: record.iconID, colorID: record.colorID,
            type: type, createdAt: Date(epochMilliseconds: record.createdAt))
    }
}
