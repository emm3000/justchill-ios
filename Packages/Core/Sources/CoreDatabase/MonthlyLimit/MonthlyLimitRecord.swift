import CoreDomain
import GRDB

struct MonthlyLimitRecord: Codable, FetchableRecord, PersistableRecord {
    static let databaseTableName = "monthly_limits"
    static let month = Column(CodingKeys.month)
    static let updatedAt = Column(CodingKeys.updatedAt)
    static let deletedAt = Column(CodingKeys.deletedAt)

    let month: String
    let amount: Int64?
    let createdAt: Int64
    let updatedAt: Int64
    let deletedAt: Int64?
}

extension MonthlyLimitChange {
    init(_ record: MonthlyLimitRecord) throws(DomainError) {
        var amount: Amount?
        if let cents = record.amount {
            amount = try Amount(storedCents: cents)
        }
        self.init(month: try Month(databaseText: record.month), amount: amount)
    }
}
