import CoreDomain
import CoreTesting
import Observation

@testable import CoreUI

/// A message, and what a test moves by hand: the time, the ledger, and whether the undo works.
final class MessageFixture {
    /// A clock that only a test moves.
    private final class Time {
        var now = ContinuousClock.now
    }

    let ledger = InMemoryLedgerVersionRepository()
    let model: MessageModel
    private(set) var undoneCount = 0
    private(set) var padsBrought = 0
    var failure: DomainError?
    /// Each undo waits until this stream is finished.
    var gate: AsyncStream<Void>?
    private let time: Time

    init() {
        let time = Time()
        self.time = time
        model = MessageModel(ledger: ledger, now: { time.now })
    }

    func pass(_ duration: Duration) {
        time.now = time.now.advanced(by: duration)
        model.endWhatIsOver()
    }

    /// Time goes by with nobody to notice, as when the system stops the app in the background.
    func passUnnoticed(_ duration: Duration) {
        time.now = time.now.advanced(by: duration)
    }

    func save(_ text: String = "Guardaste S/ 18.00 en Comida", gate: AsyncStream<Void>? = nil) {
        self.gate = gate
        model.offerUndo(of: text) { [unowned self] () async throws(DomainError) in
            if let gate = self.gate { for await _ in gate {} }
            if let failure { throw failure }
            undoneCount += 1
            ledger.write()
            // Whoever follows the ledger is told of this write before the undo ends.
            await ledger.waitUntilFollowed()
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
