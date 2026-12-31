import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreSnapshot

/// `docs/product/copy-file.md`, "Rows that are left out" and "Worked examples: one row changed".
struct LeftOutRowsTests {
    private var file: ExampleFile
    private var expected: EditableLedger

    init() throws {
        file = try ExampleFile()
        expected = try EditableLedger.example()
    }

    @Test(
        "a Movement that cannot be read is left out",
        arguments: [
            ("occurredAt", "\"2026-8-1 12:00\""),
            ("occurredAt", "\"2026-02-30T10:00:00\""),
            ("type", "\"Transfer\""),
            ("type", "\"spend\""),
            ("amountCents", "0"),
            ("amountCents", "-1850"),
            ("amountCents", "1000000000001"),
            ("accountId", "\"acc-gone\""),
        ])
    mutating func movement(name: String, json: String) throws {
        try file.set(name, of: "mov-3", in: "transactions", to: json)
        expected.removeMovements("mov-3")

        try expectLeftOut(1)
    }

    @Test("the Movements of an Account that is not in the file are left out")
    mutating func missingAccount() throws {
        try file.remove("acc-yape", from: "accounts")
        expected.accounts.removeLast()
        expected.removeMovements("mov-2", "mov-4")

        try expectLeftOut(2)
    }

    /// `ñ` as one scalar, and as `n` followed by U+0303: equal as Swift texts, and other bytes.
    @Test("two Accounts whose ids look alike are two Accounts")
    mutating func idsThatLookAlike() throws {
        try file.repeatRow("acc-yape", in: "accounts", with: "accountId", as: "\"ba\u{F1}o\"")
        try file.repeatRow("acc-yape", in: "accounts", with: "accountId", as: "\"ban\u{303}o\"")
        for id in ["ba\u{F1}o", "ban\u{303}o"] {
            expected.accounts.append(Account(id: AccountID(id), name: "Yape", type: .wallet))
        }

        try expectLeftOut(0)
    }

    @Test("a Movement that names its Account with other bytes is left out, as with any missing Account")
    mutating func accountIDThatLooksAlike() throws {
        try file.repeatRow("acc-yape", in: "accounts", with: "accountId", as: "\"ba\u{F1}o\"")
        try file.set("accountId", of: "mov-3", in: "transactions", to: "\"ban\u{303}o\"")
        expected.accounts.append(Account(id: AccountID("ba\u{F1}o"), name: "Yape", type: .wallet))
        expected.removeMovements("mov-3")

        try expectLeftOut(1)
    }

    @Test("of two Movements with one id the last stays, and the other is counted")
    mutating func repeatedMovement() throws {
        try file.repeatRow("mov-1", in: "transactions", with: "amountCents", as: "999")
        try expected.changeMovement("mov-1", cents: 999)

        try expectLeftOut(1)
    }

    @Test("a repeated row that cannot be read does not take the place of the one that can")
    mutating func repeatedUnreadableMovement() throws {
        try file.repeatRow("mov-1", in: "transactions", with: "amountCents", as: "0")

        try expectLeftOut(1)
    }

    @Test("of two Accounts with one id the last stays, and the other is counted")
    mutating func repeatedAccount() throws {
        try file.repeatRow("acc-yape", in: "accounts", with: "name", as: "\"Plin\"")
        expected.accounts[1] = Account(id: AccountID("acc-yape"), name: "Plin", type: .wallet)

        try expectLeftOut(1)
    }

    @Test("the Movements of a Category that was left out land Uncategorized")
    mutating func unreadableCategory() throws {
        try file.set(
            "categoryType", of: "9d2a0c6e-9d3b-4a2e-9d71-1a3e8d5a6b02", in: "categories", to: "\"Ambos\"")
        expected.categories.removeFirst()
        try expected.changeMovement("mov-1", isUncategorized: true)
        try expected.changeMovement("mov-3", isUncategorized: true)

        try expectLeftOut(1)
    }

    @Test(
        "a Loan that cannot be read goes with its Payments and counts one",
        arguments: [
            ("lentAt", "\"ayer\""),
            ("principalCents", "0"),
            ("principalCents", "1000000000001"),
            ("totalDueCents", "0"),
            ("totalDueCents", "1000000000001"),
        ])
    mutating func loan(name: String, json: String) throws {
        try file.set(name, of: "loan-rosa", in: "loans", to: json)
        expected.removeLoanOfRosa()

        try expectLeftOut(1)
    }

    @Test("the Payments of a Loan that is not in the file are each counted")
    mutating func missingLoan() throws {
        try file.remove("loan-rosa", from: "loans")
        expected.removeLoanOfRosa()

        try expectLeftOut(2)
    }

    @Test(
        "a Payment that cannot be read is left out",
        arguments: [
            ("method", "\"Card\""),
            ("loanId", "\"loan-gone\""),
            ("amountCents", "0"),
            ("amountCents", "-5000"),
            ("amountCents", "1000000000001"),
            ("paidAt", "\"2026-11-05\""),
        ])
    mutating func payment(name: String, json: String) throws {
        try file.set(name, of: "pay-1", in: "loanPayments", to: json)
        expected.payments.removeAll { $0.id.rawValue == "pay-1" }

        try expectLeftOut(1)
    }

    @Test(
        "a limit that cannot be read is left out",
        arguments: [
            ("month", "\"2026-13\""),
            ("month", "\"2026-7\""),
            ("month", "\"2026-07-01\""),
            ("amountCents", "-1"),
            ("amountCents", "1000000000001"),
        ])
    mutating func monthlyLimit(name: String, json: String) throws {
        try file.set(name, of: "2026-12", in: "monthlyLimits", to: json)
        expected.monthlyLimits.removeLast()

        try expectLeftOut(1)
    }

    @Test("of two limits for one Month the last stays, also when it is the one that removes it")
    mutating func repeatedMonth() throws {
        try file.set("month", of: "2026-11", in: "monthlyLimits", to: "\"2026-10\"")
        expected.monthlyLimits = [
            MonthlyLimitChange(month: try Month(year: 2026, month: 10), amount: nil), expected.monthlyLimits[2],
        ]

        try expectLeftOut(1)
    }

    @Test(
        "a row whose own id has a NUL is left out, with what names it",
        arguments: [
            ("accounts", "accountId", "acc-yape", 3), ("categories", "categoryId", "cat-mascotas", 1),
            ("transactions", "transactionId", "mov-3", 1), ("loans", "loanId", "loan-rosa", 3),
            ("loanPayments", "paymentId", "pay-1", 1),
        ])
    mutating func idWithNUL(list: String, name: String, id: String, count: Int) throws {
        try file.set(name, of: id, in: list, to: "\"\(id)\\u0000\"")
        switch list {
        case "accounts":
            expected.accounts.removeLast()
            expected.removeMovements("mov-2", "mov-4")
        case "categories":
            expected.categories.removeLast()
            try expected.changeMovement("mov-4", isUncategorized: true)
        case "transactions": expected.removeMovements("mov-3")
        case "loans": expected.removeLoanOfRosa()
        default: expected.payments.removeLast()
        }

        try expectLeftOut(count)
    }

    @Test("a Loan and its Payments that write its id with the same NUL count one")
    mutating func loanAndPaymentsWithNUL() throws {
        try file.set("loanId", of: "loan-rosa", in: "loans", to: "\"loan-rosa\\u0000\"")
        try file.set("loanId", of: "pay-1", in: "loanPayments", to: "\"loan-rosa\\u0000\"")
        try file.set("loanId", of: "pay-3", in: "loanPayments", to: "\"loan-rosa\\u0000\"")
        expected.removeLoanOfRosa()

        try expectLeftOut(1)
    }

    @Test("two ids that are equal up to a NUL are both left out")
    mutating func idsEqualUpToNUL() throws {
        try file.repeatRow("acc-yape", in: "accounts", with: "accountId", as: "\"acc\\u0000a\"")
        try file.repeatRow("acc-yape", in: "accounts", with: "accountId", as: "\"acc\\u0000b\"")

        try expectLeftOut(2)
    }

    @Test(
        "a row that names its Account or its Loan with a NUL is left out",
        arguments: [
            ("transactions", "accountId", "mov-3", "ec1cf1d3-48e3-4237-9aa0-1dd9be3e6da3"),
            ("loanPayments", "loanId", "pay-1", "loan-rosa"),
        ])
    mutating func referenceWithNUL(list: String, name: String, id: String, parent: String) throws {
        try file.set(name, of: id, in: list, to: "\"\(parent)\\u0000\"")
        expected.removeMovements(id)
        expected.payments.removeAll { $0.id.rawValue == id }

        try expectLeftOut(1)
    }

    @Test("a Movement that names its Category with a NUL lands Uncategorized")
    mutating func categoryReferenceWithNUL() throws {
        try file.set("categoryId", of: "mov-4", in: "transactions", to: "\"cat-mascotas\\u0000\"")
        try expected.changeMovement("mov-4", isUncategorized: true)

        try expectLeftOut(0)
    }

    @Test("rows left out of different lists add up")
    mutating func severalAtOnce() throws {
        try file.set("occurredAt", of: "mov-3", in: "transactions", to: "\"\"")
        try file.set("lentAt", of: "loan-rosa", in: "loans", to: "\"\"")
        try file.set("month", of: "2026-12", in: "monthlyLimits", to: "\"2026-13\"")
        expected.removeMovements("mov-3")
        expected.removeLoanOfRosa()
        expected.monthlyLimits.removeLast()

        try expectLeftOut(3)
    }

    private func expectLeftOut(_ count: Int, sourceLocation: SourceLocation = #_sourceLocation) throws {
        let reading = try SnapshotFile.read(file.bytes)

        #expect(reading.leftOutCount == count, sourceLocation: sourceLocation)
        #expect(reading.snapshot.ledger == expected.ledger, sourceLocation: sourceLocation)
    }
}
