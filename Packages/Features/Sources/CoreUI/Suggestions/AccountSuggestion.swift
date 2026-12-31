import CoreDomain

/// An Account offered to be added with one tap.
public struct AccountSuggestion: Hashable {
    public let account: SuggestedAccount
    /// It stays in its place, and cannot be tapped again.
    public let isTapped: Bool

    public init(account: SuggestedAccount, isTapped: Bool) {
        self.account = account
        self.isTapped = isTapped
    }
}
