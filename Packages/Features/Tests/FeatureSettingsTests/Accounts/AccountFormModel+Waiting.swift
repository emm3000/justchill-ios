import Observation

@testable import FeatureSettings

extension AccountFormModel {
    func wait(until isMet: @escaping @MainActor (AccountFormModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
