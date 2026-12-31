@testable import FeatureSettings

extension AccountsContents {
    var listedNames: [String] { listed.map(\.account.name) }
    var justAddedNames: [String] { justAdded.map(\.account.name) }
    var suggestedNames: [String] { suggestions.map(\.account.name) }
    var tappedNames: [String] { suggestions.filter(\.isTapped).map(\.account.name) }
}
