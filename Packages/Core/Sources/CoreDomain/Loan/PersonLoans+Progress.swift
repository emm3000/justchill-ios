/// "Ya te dio S/ 55.00 de S/ 300.00".
public struct LoanProgress: Hashable, Sendable {
    public let paid: Amount
    public let total: Amount
}

extension PersonLoans {
    /// Nil when the direction is paid, or when nothing that counts was paid.
    ///
    /// A Loan already paid counts only if its last Payment came after the day of the oldest Loan with something left:
    /// one that ended before is another story.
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
