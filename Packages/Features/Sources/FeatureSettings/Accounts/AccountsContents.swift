import CoreDomain

/// What "Con qué pagas" shows once the Accounts are read.
struct AccountsContents: Equatable {
    struct Suggestion: Hashable {
        let account: SuggestedAccount
        /// It stays in its place, and cannot be tapped again.
        let isTapped: Bool
    }

    let listed: [CountedAccount]
    /// Added with a tap since the page opened or the form last changed something.
    let justAdded: [CountedAccount]
    let suggestions: [Suggestion]

    /// `accounts` are the live ones. One of a tapped suggestion does not join the list, so that no suggestion moves.
    init(_ accounts: [CountedAccount], tapped: Set<SuggestedAccount>) {
        let tappedNames = Set(tapped.map(\.name))
        let listed = accounts.filter { !tappedNames.contains($0.account.name) }
        self.listed = listed
        justAdded = accounts.filter { tappedNames.contains($0.account.name) }
        suggestions = listed.map(\.account).missingSuggestions.map {
            Suggestion(account: $0, isTapped: tapped.contains($0))
        }
    }
}
