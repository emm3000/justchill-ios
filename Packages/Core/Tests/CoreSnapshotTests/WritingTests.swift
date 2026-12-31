import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreSnapshot

/// `docs/product/copy-file.md`, "The file" and "Each row".
struct WritingTests {
    private let exportedAt = Date(timeIntervalSince1970: 1_797_388_800)

    @Test("the example ledger is written as the example file, byte by byte")
    func writesExample() async throws {
        let snapshot = Snapshot(ledger: try ExampleLedger().ledger, exportedAt: exportedAt, appVersion: "1.0.0")

        let written = await SnapshotFile.bytes(of: snapshot)

        #expect(String(decoding: written, as: UTF8.self) == String(decoding: try ExampleFile.bytes(), as: UTF8.self))
        #expect(written == (try ExampleFile.bytes()))
    }

    @Test("what is written is read again as the same copy")
    func readsWhatItWrote() async throws {
        let snapshot = Snapshot(ledger: try ExampleLedger().ledger, exportedAt: exportedAt, appVersion: "1.0.0")

        let reading = try SnapshotFile.read(await SnapshotFile.bytes(of: snapshot))

        #expect(reading == SnapshotReading(snapshot: snapshot, leftOutCount: 0))
    }

    @Test("an empty ledger is written with every list")
    func writesEmptyLedger() async {
        let ledger = Ledger(accounts: [], categories: [], movements: [], loans: [], payments: [], monthlyLimits: [])
        let snapshot = Snapshot(ledger: ledger, exportedAt: Date(timeIntervalSince1970: 0), appVersion: "")

        let written = await SnapshotFile.bytes(of: snapshot)

        #expect(
            String(decoding: written, as: UTF8.self) == """
                {
                    "schemaVersion": 6,
                    "exportedAt": 0,
                    "appVersion": "",
                    "accounts": [],
                    "categories": [],
                    "transactions": [],
                    "recurringMovements": [],
                    "loans": [],
                    "loanPayments": [],
                    "monthlyLimits": []
                }
                """)
    }

    @Test("rows go latest first and the limits by Month, whatever order they came in; ties go by id")
    func ordersRows() async throws {
        var example = try ExampleLedger()
        let movement = example.movements[0]
        example.movements.append(
            Movement(
                id: MovementID("mov-0"), type: movement.type, amount: movement.amount, description: "",
                occurredAt: movement.occurredAt, accountID: movement.accountID, categoryID: nil))
        example.movements.reverse()
        example.loans.reverse()
        example.payments.reverse()
        example.monthlyLimits.reverse()
        let snapshot = Snapshot(ledger: example.ledger, exportedAt: exportedAt, appVersion: "1.0.0")

        let text = String(decoding: await SnapshotFile.bytes(of: snapshot), as: UTF8.self)

        #expect(values(of: "transactionId", in: text) == ["mov-0", "mov-5", "mov-4", "mov-3", "mov-2", "mov-1"])
        #expect(values(of: "personKey", in: text) == ["beto", "rosa"])
        #expect(values(of: "paymentId", in: text) == ["pay-3", "pay-2", "pay-1"])
        #expect(values(of: "month", in: text) == ["2026-10", "2026-11", "2026-12"])
    }

    @Test("any text comes back as it was, control characters included")
    func anyText() async throws {
        let controls = String(String.UnicodeScalarView((0..<0x20).compactMap { Unicode.Scalar($0) }))
        let name = "\"a\\b/c\" 👩‍👩‍👧 ñ n\u{0303} \u{2028}\u{7F}\u{FEFF}" + controls
        var example = try ExampleLedger()
        example.accounts.append(Account(id: AccountID("acc-\n"), name: name, type: .creditCard))
        let snapshot = Snapshot(ledger: example.ledger, exportedAt: exportedAt, appVersion: name)

        let read = try SnapshotFile.read(await SnapshotFile.bytes(of: snapshot)).snapshot

        #expect(Array(try #require(read.ledger.accounts.last).name.utf8) == Array(name.utf8))
        #expect(read.ledger.accounts.last?.id == AccountID("acc-\n"))
    }

    @Test("the instant keeps its milliseconds")
    func keepsMilliseconds() async throws {
        let instant = Date(timeIntervalSince1970: 1_797_388_859.999)
        let snapshot = Snapshot(ledger: try ExampleLedger().ledger, exportedAt: instant, appVersion: "")

        let written = await SnapshotFile.bytes(of: snapshot)

        #expect(String(decoding: written, as: UTF8.self).contains("\"exportedAt\": 1797388859999,"))
        #expect(try SnapshotFile.read(written).snapshot.exportedAt == instant)
    }

    private func values(of name: String, in text: String) -> [String] {
        text.matches(of: /"([^"]+)": "([^"]*)"/).filter { $0.output.1 == name }.map { String($0.output.2) }
    }
}
