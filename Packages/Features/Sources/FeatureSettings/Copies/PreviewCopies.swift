#if DEBUG
import CoreDomain
import CoreTesting
import Foundation

enum PreviewCopies {
    static let pickedFile = URL(filePath: "/justchill-backup-2026-12-15.json")
    static let noonOfDecember28 = Date(timeIntervalSince1970: 1_798_459_200)

    private static let copyMadeAt = Date(timeIntervalSince1970: 1_797_388_800)

    static let phone = ledger(movements: 6, accounts: ["Interbank"], categories: ["Gato", "Hijos"])
    static let phoneWithLongNames = ledger(
        movements: 1_399, accounts: [PreviewAccounts.longName.name, "Caja Arequipa de la bodega de mi mamá"],
        categories: [PreviewCategories.longName.name])

    static func question(
        over phone: Ledger = phone, leftOutCount: Int = 0, after change: (inout RestoreQuestion) -> Void = { _ in }
    ) -> RestoreQuestion {
        var question = RestoreQuestion(bringing: reading(leftOutCount: leftOutCount), over: phone)
        change(&question)
        return question
    }

    static func exports(
        phone: Ledger = phone, readFailure: DomainError? = nil, lastSavedAt: Date? = nil, neverEnds: Bool = false
    ) -> ExportModel {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let store = LastExportStore(file: file)
        if let lastSavedAt { store.keep(lastSavedAt) }
        return ExportModel(
            snapshots: InMemorySnapshotRepository(ledger: phone, readFailure: readFailure),
            files: files(neverEnds: neverEnds), store: store, appVersion: "1.0.0",
            clock: FixedClock(now: noonOfDecember28),
            timeZone: .gmt)
    }

    static func model(
        readFailure: DomainError? = nil, refusal: SnapshotRefusal? = nil, neverEnds: Bool = false
    ) -> RestoreModel {
        let files = files(neverEnds: neverEnds)
        if let refusal { files.answerReads(with: .failure(.snapshotRefused(refusal))) }
        return RestoreModel(
            exports: exports(), snapshots: InMemorySnapshotRepository(ledger: phone, readFailure: readFailure),
            files: files, clock: FixedClock(now: noonOfDecember28), timeZone: .gmt)
    }

    private static func files(neverEnds: Bool) -> InMemorySnapshotFiles {
        let files = InMemorySnapshotFiles(reading: .success(reading()))
        if neverEnds {
            let gate = AsyncStream<Void> { try? await Task.sleep(for: .seconds(3_600)) }
            files.holdMaking(until: gate)
            files.holdReading(until: gate)
        }
        return files
    }

    private static func reading(leftOutCount: Int = 0) -> SnapshotReading {
        SnapshotReading(
            snapshot: Snapshot(
                ledger: ledger(movements: 2, accounts: [], categories: []), exportedAt: copyMadeAt,
                appVersion: "1.0.0"),
            leftOutCount: leftOutCount)
    }

    private static func ledger(movements: Int, accounts: [String], categories: [String]) -> Ledger {
        Ledger(
            accounts: Ledger.seeded.accounts
                + accounts.map { Account(id: AccountID($0), name: $0, type: .bank) },
            categories: Ledger.seeded.categories
                + categories.map {
                    LedgerCategory(id: CategoryID($0), name: $0, iconID: "gift", colorID: "teal", type: .spend)
                },
            movements: (0..<movements).map {
                Movement(
                    id: MovementID("\($0)"), type: .spend, amount: .zero, description: "",
                    occurredAt: OccurredAt(copyMadeAt, in: .gmt), accountID: Ledger.seeded.accounts[0].id,
                    categoryID: nil)
            },
            loans: [], payments: [], monthlyLimits: [])
    }
}
#endif
