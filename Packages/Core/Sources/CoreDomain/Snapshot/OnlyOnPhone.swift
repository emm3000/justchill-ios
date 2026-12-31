/// What a Restore would lose: the rows of the phone whose id does not land.
/// `docs/product/copies.md`, "What is only on this phone".
public struct OnlyOnPhone: Hashable, Sendable {
    /// Which Monthly limits would be lost.
    public enum LostLimits: Hashable, Sendable {
        case inForce(Amount)
        case inForceAndEarlier(Amount)
        case earlier
    }

    public let movements: Int
    public let loans: Int
    /// Only those of a Loan that lands. The others are part of a lost Loan.
    public let payments: Int
    public let limits: LostLimits?
    /// Made by hand: not in the seed as it came. So are the Categories.
    public let accounts: [Account]
    public let categories: [LedgerCategory]

    public init(on phone: Ledger, landing copy: Ledger) {
        let landingMovements = Set(copy.movements.map(\.id))
        let landingLoans = Set(copy.loans.map(\.id))
        let landingPayments = Set(copy.payments.map(\.id))
        let landingAccounts = Set(copy.accounts.map(\.id))
        let landingCategories = Set(copy.categories.map(\.id))
        movements = phone.movements.count { !landingMovements.contains($0.id) }
        loans = phone.loans.count { !landingLoans.contains($0.id) }
        payments = phone.payments.count { landingLoans.contains($0.loanID) && !landingPayments.contains($0.id) }
        limits = LostLimits(on: phone.monthlyLimits, landing: copy.monthlyLimits)
        accounts = phone.accounts.filter {
            !landingAccounts.contains($0.id) && !Ledger.seeded.accounts.contains($0)
        }
        categories = phone.categories.filter {
            !landingCategories.contains($0.id) && !Ledger.seeded.categories.contains($0)
        }
    }

    public var isEmpty: Bool {
        movements == 0 && loans == 0 && payments == 0 && limits == nil && accounts.isEmpty && categories.isEmpty
    }
}

extension OnlyOnPhone.LostLimits {
    /// Both lists come in order of Month. A row with no Amount sets no limit.
    fileprivate init?(on phone: [MonthlyLimitChange], landing copy: [MonthlyLimitChange]) {
        let landingMonths = Set(copy.filter { $0.amount != nil }.map(\.month))
        let lostMonths = phone.count { $0.amount != nil && !landingMonths.contains($0.month) }
        if let inForce = phone.last?.amount, inForce != copy.last?.amount {
            self = lostMonths > 1 ? .inForceAndEarlier(inForce) : .inForce(inForce)
        } else if lostMonths > 0 {
            self = .earlier
        } else {
            return nil
        }
    }
}
