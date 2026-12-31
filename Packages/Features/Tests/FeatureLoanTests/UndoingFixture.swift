import CoreDomain
import CoreTesting
import CoreUI

/// The messages of the app, with "Deshacer" tapped as soon as it is offered.
final class UndoingFixture {
    let messages = MessageModel(ledger: InMemoryLedgerVersionRepository(), now: { ContinuousClock.now })

    /// Answers with `saved` when it was undone, as the app hands it to the pad that comes back.
    func undo<Saved>(
        _ saved: Saved, saying text: String, _ undo: @escaping () async throws(DomainError) -> Void
    ) async -> Saved? {
        var undone: Saved?
        messages.offerUndo(of: text, undo: undo) { undone = saved }
        await messages.undo()
        return undone
    }
}
