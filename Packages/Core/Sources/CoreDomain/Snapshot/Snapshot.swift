import Foundation

public struct Snapshot: Equatable, Sendable {
    public let ledger: Ledger
    public let exportedAt: Date
    public let appVersion: String

    public init(ledger: Ledger, exportedAt: Date, appVersion: String) {
        self.ledger = ledger
        self.exportedAt = exportedAt
        self.appVersion = appVersion
    }
}
