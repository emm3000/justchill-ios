import CoreDomain
import Observation

@testable import FeatureTransaction

extension HomeModel {
    var ledger: MonthLedger? {
        if case .loaded(let ledger, _) = phase { ledger } else { nil }
    }

    var answer: MonthAnswer? {
        ledger?.answer(on: today)
    }

    var isOutdated: Bool {
        if case .loaded(_, isOutdated: true) = phase { true } else { false }
    }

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
