import CoreDomain
import Observation

@testable import FeatureTransaction

extension SearchModel {
    var found: FoundMovements? {
        if case .found(let found, _) = phase { found } else { nil }
    }

    var foundIDs: [String]? {
        found?.months.flatMap(\.movements).map(\.movement.id.rawValue)
    }

    var isOutdated: Bool {
        if case .found(_, isOutdated: true) = phase { true } else { false }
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

    func wait(until isMet: @escaping @MainActor (SearchModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
