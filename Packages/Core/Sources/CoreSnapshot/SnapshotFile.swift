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

    /// Reads a file the person picked, and holds the system's permission for it meanwhile.
    @concurrent public static func read(from url: URL) async throws(DomainError) -> SnapshotReading {
        // False for a file of the app itself, which needs no permission.
        let hasPermission = url.startAccessingSecurityScopedResource()
        defer { if hasPermission { url.stopAccessingSecurityScopedResource() } }
        return try read(try await coordinatedBytes(at: url))
    }

    @concurrent public static func bytes(of snapshot: Snapshot) async -> Data {
        Data(JSONValue(snapshot).text().utf8)
    }
}
