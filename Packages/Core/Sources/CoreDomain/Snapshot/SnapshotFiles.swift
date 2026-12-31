import Foundation

/// The files that leave the phone and the one that comes back. `docs/product/copies.md`.
public protocol SnapshotFiles: Sendable {
    /// A full copy, with the name that is offered on `day`.
    func copy(of snapshot: Snapshot, on day: Day) async -> ExportedFile

    /// The table for a spreadsheet, already in a file of its own to be shared. It lasts until the next one is made.
    func table(of movements: [ListedMovement], on day: Day) async throws(DomainError) -> URL

    /// Reads and checks a file the person picked, whatever its name. Refuses with `snapshotRefused`.
    func read(from url: URL) async throws(DomainError) -> SnapshotReading
}
