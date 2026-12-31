import CoreDomain
import GRDB

extension [ListedMovement] {
    /// The whole ledger of Movements, for Buscar and for the table of a spreadsheet. Every part is read through the
    /// same `db`, so all of them are from the same moment.
    init(readingEveryMonth db: Database) throws {
        let categories = try CategoryRecord.live().fetchAll(db).map { try Category($0) }
        // Not `live()`: a Movement keeps the name of a deleted Account.
        let accounts = try AccountRecord.fetchAll(db).map { try Account($0) }
        self = try MovementRecord.live().fetchAll(db).map { record in
            let movement = try Movement(record)
            guard let account = accounts.first(where: { $0.id == movement.accountID }) else {
                throw DomainError.storageFailure
            }
            let category = categories.first { $0.id == movement.categoryID }
            return ListedMovement(movement: movement, category: category, account: account)
        }
    }
}
