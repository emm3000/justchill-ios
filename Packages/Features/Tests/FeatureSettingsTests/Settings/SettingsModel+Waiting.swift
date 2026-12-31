import Observation

@testable import FeatureSettings

extension SettingsModel {
    func wait(until isMet: @escaping @MainActor (SettingsModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
