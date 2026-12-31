import CoreDomain
import Testing

@testable import CoreDatabase

/// How "Deshacer" is told of a write that no longer lets it undo. `docs/product/undo.md`, "What ends it".
@Suite(.timeLimit(.minutes(1)))
struct GRDBLedgerVersionTests {
    private let directory: TemporaryDirectory
    private let database: AppDatabase
    private let tables: LedgerTables

    init() async throws {
        directory = try TemporaryDirectory()
        database = try AppDatabase.open(at: directory.databaseURL)
        tables = LedgerTables(database: database)
        try await tables.storePhoneInUse()
    }

    @Test("whoever follows the ledger is told of a write to any of its six tables", arguments: LedgerTables.ids.keys)
    func followsEveryTable(table: String) async throws {
        var versions = GRDBLedgerVersionRepository(database: database).versions.makeAsyncIterator()
        let before = try #require(try await versions.next(isolation: #isolation))

        // An earlier time, as with the clock moved back.
        try await tables.execute("UPDATE \(table) SET updatedAt = updatedAt - 1")

        let after = try #require(try await versions.next(isolation: #isolation))
        #expect(after != before)
    }
}
