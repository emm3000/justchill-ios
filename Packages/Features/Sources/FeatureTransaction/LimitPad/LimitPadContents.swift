import CoreDomain

struct LimitPadContents: Equatable {
    let month: Month
    let hasLimit: Bool
    let spentMonthBefore: Amount?

    init(_ ledger: MonthLedger) {
        month = ledger.month
        hasLimit = ledger.limit != nil
        let spent = ledger.movementsOfMonthBefore.total(of: .spend)
        spentMonthBefore = spent > .zero ? spent : nil
    }
}
