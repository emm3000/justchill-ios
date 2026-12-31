import Foundation

/// Remembers that the welcome was seen, for good. It is a setting of the phone and not part of the ledger, so no copy
/// carries it.
public struct WelcomeStore {
    private static let seenKey = "isWelcomeSeen"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    var isSeen: Bool {
        defaults.bool(forKey: Self.seenKey)
    }

    func noteSeen() {
        defaults.set(true, forKey: Self.seenKey)
    }
}
