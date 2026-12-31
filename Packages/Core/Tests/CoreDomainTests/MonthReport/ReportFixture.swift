import CoreDomain
import CoreTesting
import Foundation
import Testing

/// What is stored, for the tests of Resumen. Today is 27 December 2026 unless a test says otherwise.
struct ReportFixture {
    static let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    static let yape = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    static let food = category("food", "Comida")
    static let transport = category("transport", "Transporte")

    var movements: [Movement] = []
    var categories = [food, transport]
    var accounts = [cash, yape]
    var deletedAccountIDs: Set<AccountID> = []
    var limitChanges: [MonthlyLimitChange] = []

    static func category(_ id: String, _ name: String) -> CoreDomain.Category {
        CoreDomain.Category(
            id: CategoryID(id), name: name, iconID: "cart", colorID: "green", type: .spend, createdAt: .distantPast)
    }

    mutating func spend(
        _ cents: Int64,
        _ date: String,
        in category: CoreDomain.Category? = nil,
        with account: Account = cash,
        id: String? = nil
    ) throws {
        try note(.spend, cents, date, category?.id, account, id)
    }

    mutating func income(_ cents: Int64, _ date: String, with account: Account = cash) throws {
        try note(.income, cents, date, nil, account, nil)
    }

    mutating func limit(_ cents: Int64?, from year: Int, _ month: Int) throws {
        let amount = try cents.map { try Amount(cents: $0) }
        limitChanges.append(MonthlyLimitChange(month: try Month(year: year, month: month), amount: amount))
    }

    func ledger(_ year: Int, _ month: Int) throws -> MonthReportLedger {
        MonthReportLedger(
            month: try Month(year: year, month: month),
            movements: movements,
            categories: categories,
            accounts: accounts,
            deletedAccountIDs: deletedAccountIDs,
            limitChanges: limitChanges
        )
    }

    func report(_ year: Int = 2026, _ month: Int = 12, today: String = "2026-12-27") throws -> MonthReport {
        try #require(MonthReport(ledger(year, month), today: day(today)))
    }

    func day(_ date: String) throws -> Day {
        let parts = date.split(separator: "-").compactMap { Int($0) }
        return try Day(year: parts[0], month: parts[1], day: parts[2])
    }

    /// `date` is `2026-12-27`, at noon, or `2026-12-27 20:00`.
    private mutating func note(
        _ type: MovementType,
        _ cents: Int64,
        _ date: String,
        _ categoryID: CategoryID?,
        _ account: Account,
        _ id: String?
    ) throws {
        let parts = date.split(whereSeparator: { "- :".contains($0) }).compactMap { Int($0) }
        movements.append(
            Movement(
                id: MovementID(id ?? "movement \(movements.count)"),
                type: type,
                amount: try Amount(cents: cents),
                description: "",
                occurredAt: try OccurredAt(
                    year: parts[0], month: parts[1], day: parts[2],
                    hour: parts.count > 3 ? parts[3] : 12, minute: 0, second: 0),
                accountID: account.id,
                categoryID: categoryID
            ))
    }
}
