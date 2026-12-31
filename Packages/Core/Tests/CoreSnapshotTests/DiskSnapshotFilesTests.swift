import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreSnapshot

/// The files that `docs/product/copies.md` saves, shares and reads.
struct DiskSnapshotFilesTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private let files: DiskSnapshotFiles
    private let ledger: Ledger

    init() throws {
        files = DiskSnapshotFiles(tableDirectory: directory)
        ledger = try EditableLedger.example().ledger
    }

    @Test("the copy offered carries the day, and is read again as it was")
    func savesCopy() async throws {
        let snapshot = Snapshot(
            ledger: ledger, exportedAt: Date(timeIntervalSince1970: 1_797_388_800), appVersion: "1.0.0")

        let copy = await files.copy(of: snapshot, on: try Day(year: 2026, month: 12, day: 15))

        #expect(copy.name == "justchill-backup-2026-12-15.json")
        let picked = try TemporaryFile(copy.bytes)
        #expect(try await files.read(from: picked.url) == SnapshotReading(snapshot: snapshot, leftOutCount: 0))
    }

    @Test("the table is a file with its name, and the one before it is gone")
    func sharesTable() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let movements = try await InMemorySnapshotRepository(ledger: ledger).listedMovements()
        _ = try await files.table(of: [], on: try Day(year: 2026, month: 12, day: 27))

        let table = try await files.table(of: movements, on: try Day(year: 2026, month: 12, day: 28))

        #expect(try await Data(contentsOf: table) == MovementTable.bytes(of: movements))
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: directory.path)
                == ["justchill-movimientos-2026-12-28.csv"])
    }

    @Test("a table with no place to be written fails")
    func failsToWrite() async throws {
        let file = try TemporaryFile(Data())
        let blocked = DiskSnapshotFiles(tableDirectory: file.url.appending(path: "table"))

        await #expect(throws: DomainError.storageFailure) {
            try await blocked.table(of: [], on: try Day(year: 2026, month: 12, day: 28))
        }
    }
}
