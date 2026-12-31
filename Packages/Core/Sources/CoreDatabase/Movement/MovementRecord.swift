import CoreDomain
import Foundation
import GRDB

struct MovementRecord: Codable, FetchableRecord, PersistableRecord {
    enum CodingKeys: String, CodingKey {
        case movementID = "transactionId"
        case type
        case amount
        case description
        case occurredAt
        case categoryID = "categoryId"
        case accountID = "accountId"
        case createdAt
        case updatedAt
    }

    static let databaseTableName = "transactions"
    static let amount = Column(CodingKeys.amount)
    static let occurredAt = Column(CodingKeys.occurredAt)
    static let categoryID = Column(CodingKeys.categoryID)
    static let createdAt = Column(CodingKeys.createdAt)
    static let updatedAt = Column(CodingKeys.updatedAt)
    static let deletedAt = Column("deletedAt")

    let movementID: String
    let type: String
    let amount: Int64
    let description: String
    let occurredAt: String
    let categoryID: String?
    let accountID: String
    let createdAt: Int64
    let updatedAt: Int64
}

extension MovementRecord {
    static func live(_ movementID: MovementID) -> QueryInterfaceRequest<MovementRecord> {
        live().filter(key: movementID.rawValue)
    }

    static func live(in month: Month) -> QueryInterfaceRequest<MovementRecord> {
        let start = month.start.databaseText
        let end = month.next.start.databaseText
        return live().filter(occurredAt >= start && occurredAt < end)
    }

    init(_ movement: Movement, createdAt: Int64, updatedAt: Int64) throws(DomainError) {
        movementID = movement.id.rawValue
        type = movement.type.rawValue
        amount = try movement.amount.storedCents()
        description = movement.description
        occurredAt = movement.occurredAt.databaseText
        categoryID = movement.categoryID?.rawValue
        accountID = movement.accountID.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

extension Movement {
    init(_ record: MovementRecord) throws(DomainError) {
        guard let type = MovementType(rawValue: record.type) else { throw DomainError.storageFailure }
        self.init(
            id: MovementID(record.movementID),
            type: type,
            amount: try Amount(storedCents: record.amount),
            description: record.description,
            occurredAt: try OccurredAt(databaseText: record.occurredAt),
            accountID: AccountID(record.accountID),
            categoryID: record.categoryID.map { CategoryID($0) }
        )
    }
}

extension CategoryUse {
    init(_ record: MovementRecord) throws(DomainError) {
        guard let categoryID = record.categoryID else { throw DomainError.storageFailure }
        self.init(
            categoryID: CategoryID(categoryID),
            occurredAt: try OccurredAt(databaseText: record.occurredAt),
            savedAt: Date(epochMilliseconds: record.createdAt)
        )
    }
}
