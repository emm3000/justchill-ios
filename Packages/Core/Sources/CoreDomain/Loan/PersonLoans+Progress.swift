public struct LoanProgress: Hashable, Sendable {
    public let paid: Amount
    public let total: Amount
}

extension PersonLoans {
    public var progress: LoanProgress? {
        guard let openSince, let left = balance.open else { return nil }
        let total = loans.filter { $0.remaining.open != nil || $0.wasPaid(after: openSince) }
            .reduce(.zero) { $0 + $1.loan.totalDue }
        guard let paid = LoanBalance(due: total, paid: left).open else { return nil }
        return LoanProgress(paid: paid, total: total)
    }
}

extension LoanWithPayments {
    fileprivate func wasPaid(after day: Day) -> Bool {
        payments.last.map { Day($0.paidAt) > day } ?? false
    }
}
