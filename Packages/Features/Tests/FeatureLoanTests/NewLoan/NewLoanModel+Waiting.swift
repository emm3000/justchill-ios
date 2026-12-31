import CoreDomain
import Observation

@testable import FeatureLoan

extension NewLoanModel {
    var people: [Person] {
        if case .ready(let people) = phase { people } else { [] }
    }

    /// Reads until the people are on the pad. The caller cancels what it returns.
    func open() async -> Task<Void, Never> {
        let observing = Task { await observe() }
        await wait { $0.phase != .reading }
        return observing
    }

    func wait(until isMet: @escaping @MainActor (NewLoanModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }

    func type(_ digits: Digit...) {
        for digit in digits { press(.digit(digit)) }
    }
}
