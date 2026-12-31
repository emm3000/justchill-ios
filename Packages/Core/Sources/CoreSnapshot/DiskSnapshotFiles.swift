import CoreDomain
import Foundation

public struct DiskSnapshotFiles: SnapshotFiles {
    private let tableDirectory: URL

    // Nothing else can be kept in `tableDirectory`: each new table empties it.
    public init(tableDirectory: URL) {
        self.tableDirectory = tableDirectory
    }

    public func copy(of snapshot: Snapshot, on day: Day) async -> ExportedFile {
        ExportedFile(name: SnapshotFile.fileName(on: day), bytes: await SnapshotFile.bytes(of: snapshot))
    }

    public func table(of movements: [ListedMovement], on day: Day) async throws(DomainError) -> URL {
        let bytes = await MovementTable.bytes(of: movements)
        let file = tableDirectory.appending(path: MovementTable.fileName(on: day))
        do {
            // It fails when there is none yet, and then there is nothing to empty.
            try? FileManager.default.removeItem(at: tableDirectory)
            try FileManager.default.createDirectory(at: tableDirectory, withIntermediateDirectories: true)
            try bytes.write(to: file)
        } catch {
            throw DomainError.storageFailure
        }
        return file
    }

    public func read(from url: URL) async throws(DomainError) -> SnapshotReading {
        try await SnapshotFile.read(from: url)
    }
}
