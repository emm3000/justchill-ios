import CoreDomain
import Foundation

/// The file that holds a whole copy of the ledger: JSON that Android and iOS both read and write.
/// `docs/product/copy-file.md` is its contract.
public enum SnapshotFile {
    /// The only version this app writes and reads.
    static let schemaVersion: Int64 = 6

    /// The name offered for a copy saved on `day`. The person can change it.
    public static func fileName(on day: Day) -> String {
        "justchill-backup-\(day.fileText).json"
    }

    /// Whoever calls it already has the system's permission to read a file the person picked.
    @concurrent public static func read(from url: URL) async throws(DomainError) -> SnapshotReading {
        let handle: FileHandle
        do {
            handle = try FileHandle(forReadingFrom: url)
        } catch {
            throw DomainError.snapshotRefused(.cannotBeOpened)
        }
        defer { try? handle.close() }
        return try read(bytes(of: handle))
    }

    @concurrent public static func bytes(of snapshot: Snapshot) async -> Data {
        Data(JSONValue(snapshot).text().utf8)
    }
}
