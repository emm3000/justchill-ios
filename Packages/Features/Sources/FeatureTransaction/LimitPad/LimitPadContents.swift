import CoreDomain

/// What the pad of the limit knows of the current Month and of the one before.
struct LimitPadContents: Equatable {
    let month: Month
    let hasLimit: Bool
    /// Nil when nothing was spent.
    let spentMonthBefore: Amount?

    init(_ ledger: MonthLedger) {
        month = ledger.month
        hasLimit = ledger.limit != nil
        let spent = ledger.movementsOfMonthBefore.total(of: .spend)
        spentMonthBefore = spent > .zero ? spent : nil
    }
}
