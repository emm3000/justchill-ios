import CoreDomain
import CoreTesting
import Observation

@testable import CoreUI

/// A message, and what a test moves by hand: the time, the ledger, and whether the undo works.
final class MessageFixture {
    let ledger = InMemoryLedgerVersionRepository()
    private(set) var model: MessageModel!
    private(set) var undoneCount = 0
    private(set) var padsBrought = 0
    var failure: DomainError?
    private var now = ContinuousClock.now

    init() {
        model = MessageModel(ledger: ledger, now: { [unowned self] in now })
    }

    func pass(_ time: Duration) {
        now = now.advanced(by: time)
        model.endWhatIsOver()
    }

    /// Time goes by with nobody to notice, as when the system stops the app in the background.
    func passUnnoticed(_ time: Duration) {
        now = now.advanced(by: time)
    }

    /// With a `gate`, the undo waits until that stream is finished.
    func save(_ text: String = "Guardaste S/ 18.00 en Comida", gate: AsyncStream<Void>? = nil) {
        model.offerUndo(of: text) { [unowned self] () async throws(DomainError) in
            if let gate { for await _ in gate {} }
            if let failure { throw failure }
            undoneCount += 1
            ledger.write()
        } onUndone: { [unowned self] in
            padsBrought += 1
        }
    }

    /// Follows the ledger from now on. The caller cancels what it returns.
    func follow() async -> Task<Void, Never> {
        let following = Task { await model.followLedger() }
        await model.wait { $0.isFollowing }
        return following
    }
}

extension MessageModel {
    func wait(until isMet: @escaping @MainActor (MessageModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
