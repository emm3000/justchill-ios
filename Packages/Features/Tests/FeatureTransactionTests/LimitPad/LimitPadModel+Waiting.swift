import CoreDomain
import CoreUI
import Observation

@testable import FeatureTransaction

extension LimitPadModel {
    /// Nil while the pad is not shown.
    var contents: LimitPadContents? {
        if case .loaded(let contents) = phase { contents } else { nil }
    }

    /// The note as it is written.
    var noteText: String? {
        contents?.text(of: note)
    }

    /// `"1800"`
    func type(_ digits: String) {
        for digit in digits.compactMap(\.wholeNumberValue).compactMap(Digit.init) { press(.digit(digit)) }
    }

    /// Reads as the screen does, which starts again at each new request. The caller cancels what it returns.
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

    func wait(until isMet: @escaping @MainActor (LimitPadModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}
