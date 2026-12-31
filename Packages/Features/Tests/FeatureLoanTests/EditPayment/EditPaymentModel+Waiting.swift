import Observation

@testable import FeatureLoan

extension EditPaymentModel {
    /// Reads until the page has an answer. The caller cancels what it returns.
    func open() async -> Task<Void, Never> {
        let observing = Task { await observe() }
        await wait { $0.phase != .loading }
        return observing
    }

    /// Reads once, and is told of nothing that is written later: as when a change and a tap arrive at once.
    func openOnce() async {
        let observing = await open()
        observing.cancel()
        await observing.value
    }

    func wait(until isMet: @escaping @MainActor (EditPaymentModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
