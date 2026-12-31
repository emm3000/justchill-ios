import CoreDomain
import Observation

@testable import FeatureTransaction

extension HomeModel {
    /// The Month on screen, or nil while there is none.
    var ledger: MonthLedger? {
        if case .loaded(let ledger, _) = phase { ledger } else { nil }
    }

    /// What the answer says now. Nil too when nothing was ever noted.
    var answer: MonthAnswer? {
        ledger?.answer(on: today)
    }

    var isOutdated: Bool {
        if case .loaded(_, isOutdated: true) = phase { true } else { false }
    }

    /// Reads as the screen does, which starts again at each new request. The caller cancels what it returns.
    func readLikeTheScreen() -> Task<Void, Never> {
        Task {
            var reading: Task<Void, Never>?
            for await _ in Observations({ self.readRequest }) {
                reading?.cancel()
                reading = Task { await observe() }
            }
            reading?.cancel()
        }
    }

    func wait(until isMet: @escaping @MainActor (HomeModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
