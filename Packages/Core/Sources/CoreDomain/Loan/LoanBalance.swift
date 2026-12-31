/// What is left to pay, of one Loan or of several. Below zero, more was paid than was due: only a copy can bring that.
public struct LoanBalance: Hashable, Comparable, Sendable {
    static let zero = LoanBalance(cents: 0)

    public let cents: Int64

    init(cents: Int64) {
        self.cents = cents
    }

    init(due: Amount, paid: Amount) {
        cents = due.cents - paid.cents
    }

    /// Nil when nothing is left.
    public var open: Amount? {
        cents > 0 ? Amount(validCents: cents) : nil
    }

    static func + (lhs: LoanBalance, rhs: LoanBalance) -> LoanBalance {
        LoanBalance(cents: lhs.cents + rhs.cents)
    }

    public static func < (lhs: LoanBalance, rhs: LoanBalance) -> Bool {
        lhs.cents < rhs.cents
    }
}
