import CoreDomain
import GRDB

extension Ledger {
    /// What a copy carries. `docs/product/copy-file.md`, "What iOS writes".
    /// Every part is read through the same `db`, so all of them are from the same moment.
    init(reading db: Database) throws {
        let categories = try CategoryRecord.live()
            .order(CategoryRecord.createdAt, CategoryRecord.categoryID)
            .fetchAll(db)
            .map { LedgerCategory(try Category($0)) }
        let liveCategoryIDs = Set(categories.map(\.id))
        self.init(
            accounts: try AccountRecord.liveOrNamedByMovement().fetchAll(db).map { try Account($0) },
            categories: categories,
            movements: try MovementRecord.live().fetchAll(db).map { record in
                try Movement(record).keepingCategory(ifIn: liveCategoryIDs)
            },
            loans: try LoanRecord.live().fetchAll(db).map { try Loan($0) },
            payments: try PaymentRecord.live()
                .filter(LoanRecord.live().select(LoanRecord.loanID).contains(PaymentRecord.loanID))
                .fetchAll(db)
                .map { try Payment($0) },
            monthlyLimits: try MonthlyLimitRecord.live().fetchAll(db).map { try MonthlyLimitChange($0) }
        )
    }
}

extension AccountRecord {
    /// A live Movement never goes without its Account, even if that one was deleted.
    fileprivate static func liveOrNamedByMovement() -> QueryInterfaceRequest<AccountRecord> {
        let named = MovementRecord.live().select(Column(MovementRecord.CodingKeys.accountID))
        return filter(liveFilter || named.contains(accountID)).order(createdAt, accountID)
    }
}

extension LedgerCategory {
    fileprivate init(_ category: CoreDomain.Category) {
        self.init(
            id: category.id, name: category.name, iconID: category.iconID, colorID: category.colorID,
            type: category.type)
    }
}

extension Movement {
    /// Uncategorized when its Category was deleted.
    fileprivate func keepingCategory(ifIn liveIDs: Set<CategoryID>) -> Movement {
        guard let categoryID, !liveIDs.contains(categoryID) else { return self }
        return Movement(
            id: id, type: type, amount: amount, description: description, occurredAt: occurredAt,
            accountID: accountID, categoryID: nil)
    }
}
