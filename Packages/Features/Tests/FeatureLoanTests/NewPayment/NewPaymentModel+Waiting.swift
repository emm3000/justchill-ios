import CoreDomain
import Observation

@testable import FeatureLoan

extension NewPaymentModel {
    func open() async -> Task<Void, Never> {
        let observing = Task { await observe() }
        await wait { $0.phase != .reading }
        return observing
    }

    func wait(until isMet: @escaping @MainActor (NewPaymentModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }

    func type(_ amount: String) {
        for character in amount {
            guard let digit = character.wholeNumberValue.flatMap(Digit.init) else {
                press(.decimalPoint)
                continue
            }
            press(.digit(digit))
        }
    }
}
