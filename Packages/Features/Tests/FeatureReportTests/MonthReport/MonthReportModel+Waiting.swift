import CoreDomain
import Observation

@testable import FeatureReport

extension MonthReportModel {
    /// Something was read, also when it was nothing.
    var isLoaded: Bool {
        if case .loaded = phase { true } else { false }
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

    func wait(until isMet: @escaping @MainActor (MonthReportModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
