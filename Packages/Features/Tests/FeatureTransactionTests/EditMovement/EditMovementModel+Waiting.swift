import CoreDomain
import Observation

@testable import FeatureTransaction

extension EditMovementModel {
    /// Reads until the page shows its Movement. The caller cancels what it returns.
    func open() async -> Task<Void, Never> {
        let reading = readLikeTheScreen()
        await wait { $0.edited != nil && $0.phase != .loading }
        return reading
    }

    /// Reads as the screen does, which starts again at each new attempt. The caller cancels what it returns.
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
