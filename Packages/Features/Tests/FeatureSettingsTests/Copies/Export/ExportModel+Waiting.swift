import Observation

@testable import FeatureSettings

extension ExportModel {
    func wait(until isMet: @escaping @MainActor (ExportModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
