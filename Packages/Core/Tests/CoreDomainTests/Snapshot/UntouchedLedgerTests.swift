import CoreDomain
import CoreTesting
import Foundation
import Testing

/// `docs/product/copies.md`, "Untouched ledger" and the third step of "Bringing a copy".
struct UntouchedLedgerTests {
    private var phone = EditableLedger(.seeded)
    private let example: EditableLedger

    init() throws {
        example = try EditableLedger.example()
    }

    @Test("a new install is untouched, whatever the order of its rows")
    mutating func newInstall() {
        #expect(phone.ledger.isUntouched)

        phone.categories.reverse()
        #expect(phone.ledger.isUntouched)
    }

    @Test("a limit that was removed leaves it untouched")
    mutating func removedLimit() throws {
        phone.monthlyLimits = [MonthlyLimitChange(month: try Month(year: 2026, month: 12), amount: nil)]

        #expect(phone.ledger.isUntouched)
    }

    @Test("a limit touches it")
    mutating func limit() {
        phone.monthlyLimits = example.monthlyLimits

        #expect(!phone.ledger.isUntouched)
    }

    @Test("a Movement touches it")
    mutating func movement() {
        phone.movements = [example.movements[0]]

        #expect(!phone.ledger.isUntouched)
    }

    @Test("a Loan touches it")
    mutating func loan() {
        phone.loans = [example.loans[0]]

        #expect(!phone.ledger.isUntouched)
    }

    @Test("one more Account touches it")
    mutating func account() {
        phone.accounts.append(example.accounts[1])

        #expect(!phone.ledger.isUntouched)
    }

    @Test("the seeded Account with another name or type touches it")
    mutating func editedAccount() {
        let id = phone.accounts[0].id
        phone.accounts = [Account(id: id, name: "Billetera", type: .cash)]
        #expect(!phone.ledger.isUntouched)

        phone.accounts = [Account(id: id, name: "Efectivo", type: .wallet)]
        #expect(!phone.ledger.isUntouched)
    }

    @Test("a seeded Category deleted touches it")
    mutating func deletedCategory() {
        phone.categories.removeLast()

        #expect(!phone.ledger.isUntouched)
    }

    @Test(
        "a seeded Category with another name, icon or colour touches it",
        arguments: [("Mercado", "food", "orange"), ("Comida", "car", "orange"), ("Comida", "food", "red")])
    mutating func editedCategory(name: String, iconID: String, colorID: String) {
        let id = phone.categories[0].id
        phone.categories[0] = LedgerCategory(id: id, name: name, iconID: iconID, colorID: colorID, type: .spend)

        #expect(!phone.ledger.isUntouched)
    }

    @Test("a copy lands without asking only on an untouched ledger")
    func asksOverATouchedLedger() {
        let reading = reading(leftOutCount: 0)

        #expect(reading.landsWithoutAsking(over: .seeded))
        #expect(!reading.landsWithoutAsking(over: example.ledger))
    }

    @Test("with a row left out of the file it always asks")
    func asksWithARowLeftOut() {
        #expect(!reading(leftOutCount: 1).landsWithoutAsking(over: .seeded))
    }

    private func reading(leftOutCount: Int) -> SnapshotReading {
        let snapshot = Snapshot(
            ledger: example.ledger, exportedAt: Date(timeIntervalSince1970: 0), appVersion: "1.0.0")
        return SnapshotReading(snapshot: snapshot, leftOutCount: leftOutCount)
    }
}
