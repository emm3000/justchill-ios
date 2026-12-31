import CoreDomain
import CoreUI

struct AccountsContents: Equatable {
    let listed: [CountedAccount]
    let justAdded: [CountedAccount]
    let suggestions: [AccountSuggestion]

    init(_ accounts: [CountedAccount], tapped: Set<SuggestedAccount>) {
        let tappedNames = Set(tapped.map(\.name))
        let listed = accounts.filter { !tappedNames.contains($0.account.name) }
        self.listed = listed
        justAdded = accounts.filter { tappedNames.contains($0.account.name) }
        suggestions = listed.map(\.account).missingSuggestions.map {
            AccountSuggestion(account: $0, isTapped: tapped.contains($0))
        }
    }
}
