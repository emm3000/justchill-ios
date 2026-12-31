import CoreDomain
import Observation

@testable import FeatureReport

extension MonthReportModel {
    var isLoaded: Bool {
        if case .loaded = phase { true } else { false }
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

    func wait(until isMet: @escaping @MainActor (MonthReportModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
