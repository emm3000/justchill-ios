import Foundation

/// Remembers "Ahora no", for good. It is a setting of the phone and not part of the ledger, so no copy carries it.
public struct LimitOfferStore {
    private static let declinedKey = "isLimitOfferDeclined"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    var isDeclined: Bool {
        defaults.bool(forKey: Self.declinedKey)
    }

    func decline() {
        defaults.set(true, forKey: Self.declinedKey)
    }
}
