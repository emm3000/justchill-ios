import Observation

@testable import FeatureSettings

extension CategoryFormModel {
    func wait(until isMet: @escaping @MainActor (CategoryFormModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
