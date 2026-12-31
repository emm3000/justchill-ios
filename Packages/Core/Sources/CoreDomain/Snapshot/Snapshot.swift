import Foundation

/// One complete copy of the ledger. `docs/product/copy-file.md` says how it is written in a file.
public struct Snapshot: Equatable, Sendable {
    public let ledger: Ledger
    public let exportedAt: Date
    /// The version of the app that wrote it. Nothing reads it.
    public let appVersion: String

    public init(ledger: Ledger, exportedAt: Date, appVersion: String) {
        self.ledger = ledger
        self.exportedAt = exportedAt
        self.appVersion = appVersion
    }
}
