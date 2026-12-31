import Foundation

public protocol SnapshotFiles: Sendable {
    func copy(of snapshot: Snapshot, on day: Day) async -> ExportedFile

    func table(of movements: [ListedMovement], on day: Day) async throws(DomainError) -> URL

    func read(from url: URL) async throws(DomainError) -> SnapshotReading
}
