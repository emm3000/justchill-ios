import CoreDomain
import Foundation

/// What is stored in the worked examples of `docs/product/report.md`. Today is Sunday 27 December 2026.
public enum ReportExample {
    public static let food = category("food", "Comida", iconID: "food", colorID: "orange")
    public static let transport = category("transport", "Transporte", iconID: "car", colorID: "blue")
    public static let salary = category("salary", "Sueldo", iconID: "salary", colorID: "green", type: .income)
    public static let categories = [food, transport, salary]

    public static let cash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    public static let yape = Account(id: AccountID("yape"), name: "Yape", type: .wallet)
    public static let accounts = [cash, yape]

    /// The text that is shared in the document: S/ 1,157.50 in December, with an Income, and five Months before.
    public static func movements() throws -> [Movement] {
        try decemberSpends() + monthsBefore() + [movement(320_000, as: .income, on: "2026-12-01", in: salary)]
    }

    /// Seventeen with Yape and one in cash.
    public static func decemberSpends() throws -> [Movement] {
        let small = try (1...15).map { try movement(1_000, on: "2026-12-\($0)", in: food, with: yape) }
        return small + [
            try movement(60_250, on: "2026-12-16", in: food, with: yape),
            try movement(500, on: "2026-12-17", in: nil, with: yape),
            try movement(40_000, on: "2026-12-18", in: transport, with: cash),
        ]
    }

    /// November has S/ 1,300.00 up to the 27th.
    public static func monthsBefore() throws -> [Movement] {
        [
            try movement(164_000, on: "2026-07-10", in: food),
            try movement(152_000, on: "2026-08-10", in: food),
            try movement(171_000, on: "2026-09-10", in: food),
            try movement(148_000, on: "2026-10-10", in: food),
            try movement(130_000, on: "2026-11-27", in: food),
            try movement(29_000, on: "2026-11-28", in: food),
        ]
    }

    /// S/ 1,500 from September and S/ 1,800 from December.
    public static func limitChanges() throws -> [MonthlyLimitChange] {
        [
            MonthlyLimitChange(month: try Month(year: 2026, month: 9), amount: try Amount(cents: 150_000)),
            MonthlyLimitChange(month: try Month(year: 2026, month: 12), amount: try Amount(cents: 180_000)),
        ]
    }

    /// `date` is `2026-12-27`, at noon, or `2026-12-27 20:00:00`.
    public static func movement(
        _ cents: Int64, as type: MovementType = .spend, on date: String, in category: CoreDomain.Category? = nil,
        with account: Account = cash, note: String = ""
    ) throws -> Movement {
        Movement(
            id: MovementID("\(type) \(cents) \(date) \(note)"),
            type: type,
            amount: try Amount(cents: cents),
            description: note,
            occurredAt: try .fixture(date),
            accountID: account.id,
            categoryID: category?.id
        )
    }

    public static func category(
        _ id: String, _ name: String, iconID: String, colorID: String, type: CategoryType = .spend
    ) -> CoreDomain.Category {
        CoreDomain.Category(
            id: CategoryID(id), name: name, iconID: iconID, colorID: colorID, type: type, createdAt: .distantPast)
    }
}
