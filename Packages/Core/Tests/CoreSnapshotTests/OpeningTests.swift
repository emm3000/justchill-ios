import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import CoreSnapshot

/// The file on disk: its size, and a file the system does not give.
struct OpeningTests {
    private static let limit = 67_108_864

    @Test("a file on disk is read")
    func readsFile() async throws {
        let file = try TemporaryFile(try ExampleFile.bytes())

        let reading = try await SnapshotFile.read(from: file.url)

        #expect(reading.snapshot.ledger == (try EditableLedger.example().ledger))
    }

    @Test("a file of exactly 64 MiB is accepted")
    func largestFile() async throws {
        let example = try ExampleFile.bytes()
        let file = try TemporaryFile(example + Data(repeating: 0x20, count: Self.limit - example.count))

        let reading = try await SnapshotFile.read(from: file.url)

        #expect(reading.snapshot.ledger == (try EditableLedger.example().ledger))
    }

    @Test("one byte more is too large, whatever it holds")
    func tooLarge() async throws {
        let file = try TemporaryFile(Data(repeating: 0x20, count: Self.limit + 1))

        await #expect(throws: DomainError.snapshotRefused(.tooLarge)) {
            try await SnapshotFile.read(from: file.url)
        }
    }

    @Test("a file above the limit is refused without being read whole")
    func stopsReading() throws {
        let file = try TemporaryFile(Data())
        let handle = try FileHandle(forUpdating: file.url)
        try handle.truncate(atOffset: UInt64(Self.limit) * 2)
        try handle.seek(toOffset: 0)

        #expect(throws: DomainError.snapshotRefused(.tooLarge)) { try SnapshotFile.bytes(of: handle) }
        #expect(try handle.offset() == UInt64(Self.limit) + 1)
    }

    @Test("a file that is not there cannot be opened")
    func missingFile() async {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

        await #expect(throws: DomainError.snapshotRefused(.cannotBeOpened)) {
            try await SnapshotFile.read(from: url)
        }
    }

    @Test("a folder cannot be opened")
    func folder() async {
        await #expect(throws: DomainError.snapshotRefused(.cannotBeOpened)) {
            try await SnapshotFile.read(from: FileManager.default.temporaryDirectory)
        }
    }
}
