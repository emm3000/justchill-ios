import CoreDomain
import Observation

@testable import FeatureReport

extension CategoryReportModel {
    /// Something was read, also when the Category is gone.
    var isLoaded: Bool {
        if case .loaded = phase { true } else { false }
    }

    var isOutdated: Bool {
        if case .loaded(_, isOutdated: true) = phase { true } else { false }
    }

    func wait(until isMet: @escaping @MainActor (CategoryReportModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
