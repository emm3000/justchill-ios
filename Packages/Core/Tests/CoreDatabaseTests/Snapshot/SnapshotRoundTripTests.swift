import CoreDatabase
import CoreDomain
import CoreSnapshot
import CoreTesting
import Foundation
import Testing

/// `docs/product/copies.md`, "There and back": from the database of one phone to a file, and to another phone.
struct SnapshotRoundTripTests {
    @Test("the ledger of the example file, saved and brought to a new phone, is the same", .timeLimit(.minutes(1)))
    func bringsTheSameLedger() async throws {
        let oldPhone = try Phone()
        let newPhone = try Phone()
        let example = try EditableLedger.example().ledger
        _ = try await oldPhone.snapshots.restore(example, replacing: .seeded)

        let saved = try await oldPhone.saveCopy()
        let reading = try await SnapshotFile.read(from: saved)
        #expect(reading.landsWithoutAsking(over: try await newPhone.snapshots.ledger()))
        _ = try await newPhone.snapshots.restore(reading.snapshot.ledger, replacing: newPhone.snapshots.ledger())

        #expect(try await newPhone.snapshots.ledger() == example)
        #expect(try await Data(contentsOf: newPhone.saveCopy()) == Data(contentsOf: saved))
    }
}

/// A database and a folder of its own.
private struct Phone {
    let directory: TemporaryDirectory
    let snapshots: GRDBSnapshotRepository

    init() throws {
        directory = try TemporaryDirectory()
        snapshots = GRDBSnapshotRepository(
            database: try AppDatabase.open(at: directory.databaseURL), clock: try FixedClock("2026-12-28T18:45:00Z"))
    }

    func saveCopy() async throws -> URL {
        let snapshot = Snapshot(
            ledger: try await snapshots.ledger(), exportedAt: Date(timeIntervalSince1970: 0), appVersion: "1.0.0")
        let file = directory.databaseURL.deletingLastPathComponent().appending(path: "copy.json")
        try await SnapshotFile.bytes(of: snapshot).write(to: file)
        return file
    }
}
