import CoreDomain
import Foundation

public enum SnapshotFile {
    static let schemaVersion: Int64 = 6

    public static func fileName(on day: Day) -> String {
        "justchill-backup-\(day.fileText).json"
    }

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
