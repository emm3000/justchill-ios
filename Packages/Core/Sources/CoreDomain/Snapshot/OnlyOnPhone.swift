public struct OnlyOnPhone: Hashable, Sendable {
    public enum LostLimits: Hashable, Sendable {
        case inForce(Amount)
        case inForceAndEarlier(Amount)
        case earlier
    }

    public let movements: Int
    public let loans: Int
    public let payments: Int
    public let limits: LostLimits?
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
