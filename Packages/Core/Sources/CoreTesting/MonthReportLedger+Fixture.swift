import CoreDomain

extension MonthReportLedger {
    /// What a repository would read with this stored. `accounts` holds the one of each Movement, deleted ones too,
    /// and `categories` only the live ones.
    public init(
        month: Month,
        movements: [Movement],
        categories: [CoreDomain.Category] = [],
        accounts: [Account],
        deletedAccountIDs: Set<AccountID> = [],
        limitChanges: [MonthlyLimitChange] = []
    ) {
        let days = movements.map { Day($0.occurredAt) }
        var span: LedgerSpan?
        if let first = days.min(), let last = days.max() {
            span = LedgerSpan(first: first, last: last)
        }
        let listed = movements.filter { $0.occurredAt.month == month }.map { movement in
            guard let account = accounts.first(where: { $0.id == movement.accountID }) else {
                preconditionFailure("A ledger needs the Account of each Movement in `accounts`")
            }
            let category = categories.first { $0.id == movement.categoryID }
            return ListedMovement(movement: movement, category: category, account: account)
        }
        let earlierMonths = month.lastMonths.filter { $0 < month.previous }
        self.init(
            monthLedger: MonthLedger(
                month: month,
                listed: listed,
                movementsOfMonthBefore: movements.filter { $0.occurredAt.month == month.previous },
                span: span,
                limitChanges: limitChanges
            ),
            earlier: movements.filter { earlierMonths.contains($0.occurredAt.month) },
            categories: categories,
            liveAccountIDs: Set(accounts.map(\.id)).subtracting(deletedAccountIDs)
        )
    }
}
