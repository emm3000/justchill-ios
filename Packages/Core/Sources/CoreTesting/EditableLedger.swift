import CoreDomain

/// A ledger whose rows a test can change one by one. `Ledger` itself does not change.
public struct EditableLedger: Sendable {
    public var accounts: [Account]
    public var categories: [LedgerCategory]
    public var movements: [Movement]
    public var loans: [Loan]
    public var payments: [Payment]
    public var monthlyLimits: [MonthlyLimitChange]

    public var ledger: Ledger {
        Ledger(
            accounts: accounts, categories: categories, movements: movements, loans: loans, payments: payments,
            monthlyLimits: monthlyLimits)
    }

    public init(_ ledger: Ledger) {
        accounts = ledger.accounts
        categories = ledger.categories
        movements = ledger.movements
        loans = ledger.loans
        payments = ledger.payments
        monthlyLimits = ledger.monthlyLimits
    }

    /// What the example file holds, written by hand from the tables of `docs/product/copy-file.md`.
    public static func example() throws -> EditableLedger {
        let cash = AccountID("ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3")
        let yape = AccountID("acc-yape")
        let food = CategoryID("9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02")
        let salary = CategoryID("e2f3a4b5-6c7d-4f8a-d9e1-f2a3b4c501")
        let pets = CategoryID("cat-mascotas")
        let accounts = [
            Account(id: cash, name: "Efectivo", type: .cash),
            Account(id: yape, name: "Yape", type: .wallet),
        ]
        let categories = [
            LedgerCategory(id: food, name: "Comida", iconID: "food", colorID: "orange", type: .spend),
            LedgerCategory(id: salary, name: "Sueldo", iconID: "salary", colorID: "green", type: .income),
            LedgerCategory(id: pets, name: "Mascotas", iconID: "gift", colorID: "teal", type: .spend),
        ]
        let movements: [Movement] = [
            try .example("mov-5", .spend, 700, "Taxi, \"ida\"", on: "2026-12-15 08:15:00", cash, nil),
            try .example("mov-4", .spend, 4_590, "", on: "2026-12-14 19:30:00", yape, pets),
            try .example("mov-3", .spend, 1_850, "Menú con Ana", on: "2026-12-14 13:05:20", cash, food),
            try .example("mov-2", .income, 320_000, "", on: "2026-12-01 09:00:00", yape, salary),
            try .example("mov-1", .spend, 125_050, "Cena de la oficina", on: "2026-11-27 20:00:00", cash, food),
        ]
        let loans = [
            Loan(
                id: LoanID("loan-beto"), direction: .borrowed,
                person: Person(name: "Beto", key: PersonKey(stored: "beto")),
                principal: try Amount(cents: 40_000), interest: .none, totalDue: try Amount(cents: 40_000), note: "",
                lentAt: try .fixture("2026-11-20 18:00:00")),
            Loan(
                id: LoanID("loan-rosa"), direction: .lent,
                person: Person(name: "Rosa", key: PersonKey(stored: "rosa")),
                principal: try Amount(cents: 30_000), interest: Interest(stored: 1_000),
                totalDue: try Amount(cents: 33_000), note: "Pasaje", lentAt: try .fixture("2026-10-05 10:30:00")),
        ]
        let payments: [Payment] = [
            try .example("pay-3", of: "loan-rosa", 8_000, .transfer, on: "2026-12-05 12:00:00", ""),
            try .example("pay-2", of: "loan-beto", 7_000, .transfer, on: "2026-12-02 09:00:00", "Primera parte"),
            try .example("pay-1", of: "loan-rosa", 5_000, .cash, on: "2026-11-05 17:45:00", ""),
        ]
        let monthlyLimits = [
            MonthlyLimitChange(month: try Month(year: 2026, month: 10), amount: try Amount(cents: 150_000)),
            MonthlyLimitChange(month: try Month(year: 2026, month: 11), amount: nil),
            MonthlyLimitChange(month: try Month(year: 2026, month: 12), amount: try Amount(cents: 200_000)),
        ]
        return EditableLedger(
            Ledger(
                accounts: accounts, categories: categories, movements: movements, loans: loans, payments: payments,
                monthlyLimits: monthlyLimits))
    }

    public mutating func removeMovements(_ ids: String...) {
        movements.removeAll { ids.contains($0.id.rawValue) }
    }

    /// Changes only what is given.
    public mutating func changeMovement(
        _ id: String, cents: Int64? = nil, on occurredAt: String? = nil, isUncategorized: Bool = false
    ) throws {
        movements = try movements.map { movement in
            guard movement.id.rawValue == id else { return movement }
            return Movement(
                id: movement.id, type: movement.type,
                amount: try cents.map { try Amount(cents: $0) } ?? movement.amount,
                description: movement.description,
                occurredAt: try occurredAt.map { try .fixture($0) } ?? movement.occurredAt,
                accountID: movement.accountID,
                categoryID: isUncategorized ? nil : movement.categoryID)
        }
    }

    public mutating func removeLoanOfRosa() {
        loans.removeAll { $0.id.rawValue == "loan-rosa" }
        payments.removeAll { $0.loanID.rawValue == "loan-rosa" }
    }
}

extension Movement {
    fileprivate static func example(
        _ id: String, _ type: MovementType, _ cents: Int64, _ note: String, on occurredAt: String,
        _ accountID: AccountID, _ categoryID: CategoryID?
    ) throws -> Movement {
        Movement(
            id: MovementID(id), type: type, amount: try Amount(cents: cents), description: note,
            occurredAt: try .fixture(occurredAt), accountID: accountID, categoryID: categoryID)
    }
}

extension Payment {
    fileprivate static func example(
        _ id: String, of loanID: String, _ cents: Int64, _ method: PaymentMethod, on paidAt: String, _ note: String
    ) throws -> Payment {
        Payment(
            id: PaymentID(id), loanID: LoanID(loanID), amount: try Amount(cents: cents), method: method,
            paidAt: try .fixture(paidAt), note: note)
    }
}
