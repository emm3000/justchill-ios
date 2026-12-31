import CoreDomain
import Observation

@testable import FeatureTransaction

extension EditMovementModel {
    func open() async -> Task<Void, Never> {
        let reading = readLikeTheScreen()
        await wait { $0.edited != nil }
        return reading
    }

    func readLikeTheScreen() -> Task<Void, Never> {
        Task {
            var reading: Task<Void, Never>?
            for await _ in Observations({ self.readAttempt }) {
                reading?.cancel()
                reading = Task { await observe() }
            }
            reading?.cancel()
        }
    }

    func wait(until isMet: @escaping @MainActor (EditMovementModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
