import CoreDomain
import Foundation

/// The names and their order are those of the tables in `docs/product/copy-file.md`.
/// Every name is written, also with `null` or `[]`: Android refuses a file that lacks one.
extension JSONValue {
    private static let currency = "PEN"

    init(_ snapshot: Snapshot) {
        let ledger = snapshot.ledger
        self = .object([
            ("schemaVersion", .number(SnapshotFile.schemaVersion)),
            ("exportedAt", .number(snapshot.exportedAt.epochMilliseconds)),
            ("appVersion", .text(snapshot.appVersion)),
            ("accounts", .list(ledger.accounts.map { JSONValue($0) })),
            ("categories", .list(ledger.categories.map { JSONValue($0) })),
            ("transactions", .list(ledger.movements.map { JSONValue($0) })),
            // iOS keeps no recurring Movements (ADR 021, decision 6).
            ("recurringMovements", .list([])),
            ("loans", .list(ledger.loans.map { JSONValue($0) })),
            ("loanPayments", .list(ledger.payments.map { JSONValue($0) })),
            ("monthlyLimits", .list(ledger.monthlyLimits.map { JSONValue($0) })),
        ])
    }

    private init(_ account: Account) {
        self = .object([
            ("accountId", .text(account.id.rawValue)),
            ("name", .text(account.name)),
            ("type", .text(account.type.rawValue)),
            ("currency", .text(JSONValue.currency)),
        ])
    }

    private init(_ category: LedgerCategory) {
        self = .object([
            ("categoryId", .text(category.id.rawValue)),
            ("name", .text(category.name)),
            ("icon", .text(category.iconID)),
            ("color", .text(category.colorID)),
            ("categoryType", .text(category.type.rawValue)),
        ])
    }

    private init(_ movement: Movement) {
        self = .object([
            ("transactionId", .text(movement.id.rawValue)),
            ("type", .text(movement.type.rawValue)),
            ("amountCents", .number(movement.amount.cents)),
            ("description", .text(movement.description)),
            ("occurredAt", .text(movement.occurredAt.fileText)),
            ("accountId", .text(movement.accountID.rawValue)),
            ("categoryId", movement.categoryID.map { .text($0.rawValue) } ?? .null),
        ])
    }

    private init(_ loan: Loan) {
        self = .object([
            ("loanId", .text(loan.id.rawValue)),
            ("personName", .text(loan.person.name)),
            ("personKey", .text(loan.person.key.rawValue)),
            ("principalCents", .number(loan.principal.cents)),
            ("interestBps", .number(Int64(loan.interest.basisPoints))),
            ("totalDueCents", .number(loan.totalDue.cents)),
            ("note", .text(loan.note)),
            ("lentAt", .text(loan.lentAt.fileText)),
            ("direction", .text(loan.direction.rawValue)),
        ])
    }

    private init(_ payment: Payment) {
        self = .object([
            ("paymentId", .text(payment.id.rawValue)),
            ("loanId", .text(payment.loanID.rawValue)),
            ("amountCents", .number(payment.amount.cents)),
            ("method", .text(payment.method.rawValue)),
            ("paidAt", .text(payment.paidAt.fileText)),
            ("note", .text(payment.note)),
        ])
    }

    private init(_ change: MonthlyLimitChange) {
        self = .object([
            ("month", .text(change.month.fileText)),
            ("amountCents", change.amount.map { .number($0.cents) } ?? .null),
        ])
    }
}

extension OccurredAt {
    /// `2026-12-14T13:05:20`.
    fileprivate var fileText: String {
        month.fileText + String(format: "-%02d", day) + String(format: "T%02d:%02d:%02d", hour, minute, second)
    }
}

extension Month {
    /// `2026-07`.
    fileprivate var fileText: String {
        String(format: "%04d-%02d", year, number)
    }
}
