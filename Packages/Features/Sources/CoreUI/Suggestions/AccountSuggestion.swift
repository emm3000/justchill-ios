import CoreDomain

public struct AccountSuggestion: Hashable {
    public let account: SuggestedAccount
    public let isTapped: Bool

    public init(account: SuggestedAccount, isTapped: Bool) {
        self.account = account
        self.isTapped = isTapped
    }
}
