import Observation

@testable import FeatureSettings

extension RestoreModel {
    func wait(until isMet: @escaping @MainActor (RestoreModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
