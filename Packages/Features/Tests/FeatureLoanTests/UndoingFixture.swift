import CoreDomain
import CoreTesting
import CoreUI

final class UndoingFixture {
    let messages = MessageModel(ledger: InMemoryLedgerVersionRepository(), now: { ContinuousClock.now })

    func undo<Saved>(
        _ saved: Saved, saying text: String, _ undo: @escaping () async throws(DomainError) -> Void
    ) async -> Saved? {
        var undone: Saved?
        messages.offerUndo(of: text, undo: undo) { undone = saved }
        await messages.undo()
        return undone
    }
}
