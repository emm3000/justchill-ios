import CoreDomain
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

    static let databaseTableName: String = "transactions"
    static let occurredAt: Column = Column(CodingKeys.occurredAt)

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
    static let account: BelongsToAssociation<MovementRecord, AccountRecord> =
        belongsTo(AccountRecord.self, using: ForeignKey(["accountId"], to: ["accountId"]))
    static let category: BelongsToAssociation<MovementRecord, CategoryRecord> =
        belongsTo(CategoryRecord.self, using: ForeignKey(["categoryId", "type"], to: ["categoryId", "categoryType"]))
}

extension MovementRecord {
    init(_ movement: Movement, writtenAt epochMilliseconds: Int64) {
        movementID = movement.id.rawValue
        type = movement.type.rawValue
        amount = movement.amount.cents
        description = movement.description
        occurredAt = movement.occurredAt.databaseText
        categoryID = movement.categoryID?.rawValue
        accountID = movement.accountID.rawValue
        createdAt = epochMilliseconds
        updatedAt = epochMilliseconds
    }
}

extension Movement {
    init(_ record: MovementRecord) throws(DomainError) {
        guard let type: MovementType = MovementType(rawValue: record.type) else { throw DomainError.storageFailure }
        self.init(
            id: MovementID(record.movementID),
            MovementInsert(
                type: type,
                amount: try Amount(cents: record.amount),
                description: record.description,
                occurredAt: try OccurredAt(databaseText: record.occurredAt),
                accountID: AccountID(record.accountID),
                categoryID: record.categoryID.map { (rawValue: String) -> CategoryID in CategoryID(rawValue) }
            )
        )
    }
}
