import CoreDomain
import Observation

@testable import FeatureTransaction

extension SplitModel {
    func open() async -> Task<Void, Never> {
        let reading = readLikeTheScreen()
        await wait { $0.contents != nil }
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

    func wait(until isMet: @escaping @MainActor (SplitModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }

    func add(_ names: String...) {
        for name in names {
            changeName(to: name)
            addTyped()
        }
    }

    func changeShare(of name: String, cents: Int64) throws {
        changeShare(of: PersonKey(name), to: try Amount(cents: cents))
    }

    var names: [String] {
        contents?.people.map(\.person.name) ?? []
    }

    var shares: [Int64] {
        guard let shares = contents?.shares else { return [] }
        return shares.others.map(\.amount.cents) + [shares.own.cents]
    }
}
