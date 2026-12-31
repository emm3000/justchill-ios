import CoreDomain
import Observation

@testable import FeatureTransaction

extension AmountPadModel {
    func open() async -> Task<Void, Never> {
        let observing = Task { await observe() }
        await wait { $0.isReady }
        return observing
    }

    func observeUntilFailure() async {
        let observing = Task { await observe() }
        await wait { $0.phase == .failed }
        observing.cancel()
        await observing.value
    }

    func wait(until isMet: @escaping @MainActor (AmountPadModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }

    func type(_ digits: Digit...) {
        for digit in digits {
            enter(digit)
        }
    }

    private var isReady: Bool {
        if case .ready = phase { true } else { false }
    }
}
