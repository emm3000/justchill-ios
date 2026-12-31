import Observation

@testable import FeatureSettings

extension AccountsModel {
    /// What is on screen, or nil while there is nothing.
    var page: AccountsPage? {
        if case .loaded(let page, _) = phase { page } else { nil }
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

extension AccountsPage {
    var listedNames: [String] { listed.map(\.account.name) }
    var justAddedNames: [String] { justAdded.map(\.account.name) }
    var suggestedNames: [String] { suggestions.map(\.account.name) }
    var tappedNames: [String] { suggestions.filter(\.isTapped).map(\.account.name) }
}
