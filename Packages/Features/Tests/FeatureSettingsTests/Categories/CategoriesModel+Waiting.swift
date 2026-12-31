import Observation

@testable import FeatureSettings

extension CategoriesModel {
    var contents: CategoriesContents? {
        if case .loaded(let contents, _) = phase { contents } else { nil }
    }

    var isOutdated: Bool {
        if case .loaded(_, isOutdated: true) = phase { true } else { false }
    }

    func wait(until isMet: @escaping @MainActor (CategoriesModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
