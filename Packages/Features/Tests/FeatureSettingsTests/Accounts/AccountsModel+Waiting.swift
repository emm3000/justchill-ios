import Observation

@testable import FeatureSettings

extension AccountsModel {
    /// What is on screen, or nil while there is nothing.
    var contents: AccountsContents? {
        if case .loaded(let contents, _) = phase { contents } else { nil }
    }

    var isOutdated: Bool {
        if case .loaded(_, isOutdated: true) = phase { true } else { false }
    }

    func wait(until isMet: @escaping @MainActor (AccountsModel) -> Bool) async {
        for await met in Observations({ isMet(self) }) where met {
            return
        }
    }
}

extension AccountsContents {
    var listedNames: [String] { listed.map(\.account.name) }
    var justAddedNames: [String] { justAdded.map(\.account.name) }
    var suggestedNames: [String] { suggestions.map(\.account.name) }
    var tappedNames: [String] { suggestions.filter(\.isTapped).map(\.account.name) }
}
