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
