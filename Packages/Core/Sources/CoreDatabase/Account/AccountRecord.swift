import CoreDomain
import GRDB

struct AccountRecord: Codable, FetchableRecord, PersistableRecord {
    enum CodingKeys: String, CodingKey {
        case accountID = "accountId"
        case name
        case type
        case currency
        case createdAt
        case updatedAt
    }

    static let databaseTableName = "accounts"
    static let accountID = Column(CodingKeys.accountID)
    static let name = Column(CodingKeys.name)
    static let type = Column(CodingKeys.type)
    static let createdAt = Column(CodingKeys.createdAt)
    static let updatedAt = Column(CodingKeys.updatedAt)

    let accountID: String
    let name: String
    let type: String
    let currency: String
    let createdAt: Int64
    let updatedAt: Int64
}

extension AccountRecord {
    init(_ account: Account, writtenAt epochMilliseconds: Int64) {
        accountID = account.id.rawValue
        name = account.name
        type = account.type.rawValue
        currency = "PEN"
        createdAt = epochMilliseconds
        updatedAt = epochMilliseconds
    }

    static func live(_ id: AccountID) -> QueryInterfaceRequest<AccountRecord> {
        live().filter(accountID == id.rawValue)
    }

    static func liveMovements(of id: AccountID) -> QueryInterfaceRequest<MovementRecord> {
        MovementRecord.live().filter(Column(MovementRecord.CodingKeys.accountID) == id.rawValue)
    }

    /// The order of "Con qué pagas" and of every choice of an Account.
    static func liveOldestFirst() -> QueryInterfaceRequest<AccountRecord> {
        live().order(createdAt, accountID)
    }
}

extension Account {
    init(_ record: AccountRecord) throws(DomainError) {
        guard let type = AccountType(rawValue: record.type) else { throw DomainError.storageFailure }
        self.init(id: AccountID(record.accountID), name: record.name, type: type)
    }
}
