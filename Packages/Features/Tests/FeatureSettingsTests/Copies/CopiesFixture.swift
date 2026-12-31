import CoreDomain
import CoreTesting
import Foundation

@testable import FeatureSettings

/// The phone and the file of the worked examples in `docs/product/copies.md`: 28 December 2026, in Lima, and the
/// example file, made on the 15th.
final class CopiesFixture {
    let snapshots: InMemorySnapshotRepository
    let files: InMemorySnapshotFiles
    let clock: MovableClock
    let copy: SnapshotReading
    let picked = URL(filePath: "/picked.json")
    private let storeFile = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private let lima: TimeZone

    init(phone: Ledger = .seeded, leftOutCount: Int = 0) throws {
        lima = try .fixture("America/Lima")
        clock = try MovableClock("2026-12-28T18:45:00Z")
        copy = try Self.reading(of: EditableLedger.example().ledger, leftOutCount: leftOutCount)
        snapshots = InMemorySnapshotRepository(ledger: phone)
        files = InMemorySnapshotFiles(reading: .success(copy))
    }

    deinit {
        try? FileManager.default.removeItem(at: storeFile)
    }

    static func reading(of ledger: Ledger, leftOutCount: Int = 0) throws -> SnapshotReading {
        let madeAt = try FixedClock("2026-12-16T02:40:00Z").now
        return SnapshotReading(
            snapshot: Snapshot(ledger: ledger, exportedAt: madeAt, appVersion: "1.0.0"), leftOutCount: leftOutCount)
    }

    /// The phone in use of the worked example.
    static func phoneInUse() throws -> EditableLedger {
        var phone = try EditableLedger.example()
        let interbank = Account(id: AccountID("acc-interbank"), name: "Interbank", type: .bank)
        phone.accounts = [phone.accounts[0], interbank]
        phone.categories =
            Ledger.seeded.categories
            + ["Gato", "Hijos"].map {
                LedgerCategory(id: CategoryID("cat-\($0)"), name: $0, iconID: "gift", colorID: "teal", type: .spend)
            }
        phone.removeMovements("mov-5")
        try phone.changeMovement("mov-3", cents: 990)
        phone.movements += try ["mov-6", "mov-7"].map { try movement($0) }
        phone.loans = [phone.loans[1], try loan("loan-carla", of: "Carla")]
        phone.payments = try [("pay-1", "loan-rosa"), ("pay-9", "loan-rosa"), ("pay-c", "loan-carla")].map {
            try payment($0, of: $1)
        }
        phone.monthlyLimits = [try limit(2026, 11, 100_000), try limit(2026, 12, 180_000)]
        return phone
    }

    static func movement(_ id: String) throws -> Movement {
        Movement(
            id: MovementID(id), type: .spend, amount: try Amount(cents: 100), description: "",
            occurredAt: try .fixture("2026-12-20"), accountID: Ledger.seeded.accounts[0].id, categoryID: nil)
    }

    static func loan(_ id: String, of person: String) throws -> Loan {
        try LoanWithPayments.fixture(id, person: person, cents: 5_000, on: "2026-12-20").loan
    }

    static func payment(_ id: String, of loanID: String) throws -> Payment {
        Payment(
            id: PaymentID(id), loanID: LoanID(loanID), amount: try Amount(cents: 100), method: .cash,
            paidAt: try .fixture("2026-12-21"), note: "")
    }

    static func limit(_ year: Int, _ month: Int, _ cents: Int64?) throws -> MonthlyLimitChange {
        MonthlyLimitChange(
            month: try Month(year: year, month: month), amount: try cents.map { try Amount(cents: $0) })
    }

    /// Another one reads the same date of the last copy, as the app does when it opens again.
    func makeExports() -> ExportModel {
        ExportModel(
            snapshots: snapshots, files: files, store: LastExportStore(file: storeFile), appVersion: "1.0.0",
            clock: clock, timeZone: lima)
    }

    func makeModel(exports: ExportModel? = nil) -> RestoreModel {
        RestoreModel(
            exports: exports ?? makeExports(), snapshots: snapshots, files: files, clock: clock, timeZone: lima)
    }

    /// A model with the question open.
    func ask() async -> RestoreModel {
        let model = makeModel()
        _ = await model.bring(from: picked)
        return model
    }
}
