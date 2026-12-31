import CoreDomain
import Observation

@testable import FeatureLoan

extension DebtsModel {
    var ledger: LoanLedger? {
        if case .loaded(let ledger, _) = phase { ledger } else { nil }
    }

    var isOutdated: Bool {
        if case .loaded(_, isOutdated: true) = phase { true } else { false }
    }

    func readLikeTheScreen() -> Task<Void, Never> {
        Task {
            var reading: Task<Void, Never>?
            for await _ in Observations({ self.readAttempt }) {
                reading?.cancel()
                reading = Task { await observe() }
            }
            reading?.cancel()
        }
    }

    func wait(until isMet: @escaping @MainActor (DebtsModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
