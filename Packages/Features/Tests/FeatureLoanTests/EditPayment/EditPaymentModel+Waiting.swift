import Observation

@testable import FeatureLoan

extension EditPaymentModel {
    func open() async -> Task<Void, Never> {
        let observing = Task { await observe() }
        await wait { $0.phase != .loading }
        return observing
    }

    func openAndStopReading() async {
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
