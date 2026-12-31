import CoreDomain
import CoreTesting
import Foundation
import Testing

@testable import FeatureSettings

/// `docs/product/copies.md`, "The table for a spreadsheet".
@Suite(.timeLimit(.minutes(1)))
struct ShareTableTests {
    private let fixture: CopiesFixture
    private let model: ExportModel

    init() throws {
        fixture = try CopiesFixture(phone: try EditableLedger.example().ledger)
        model = fixture.makeExports()
    }

    @Test("the table made is shared, with the day in its name, and is no copy")
    func shares() async {
        await model.shareTable()
        #expect(model.tableToShare?.lastPathComponent == "table-12-28.csv")
        #expect(!model.acceptsTaps)

        model.shared()

        #expect(model.acceptsTaps)
        #expect(model.secondLine == "No tenemos registro de uno")
    }

    @Test("a ledger that cannot be read makes no table")
    func failsToRead() async {
        fixture.snapshots.failReads(with: .storageFailure)

        await model.shareTable()

        #expect(model.answer(on: .settings)?.text == "No pudimos armar la tabla. Prueba otra vez.")
        #expect(model.acceptsTaps)
    }

    @Test("a table that cannot be written says the same")
    func failsToWrite() async {
        fixture.files.failTables(with: .storageFailure)

        await model.shareTable()

        #expect(model.answer(on: .settings) == .tableNotMade)
        #expect(model.acceptsTaps)
    }

    @Test("when Ajustes was left nothing is shared, and the failure waits there")
    func waitsForReturn() async {
        let (gate, opening) = AsyncStream.makeStream(of: Void.self)
        fixture.files.holdMaking(until: gate)
        let making = Task { await model.shareTable() }
        await model.wait { $0.isMaking }

        model.pageLeft(.settings)
        opening.finish()
        await making.value

        #expect(model.phase == .idle)
        #expect(model.answer(on: .settings) == .tableNotMade)
    }
}
