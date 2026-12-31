import Foundation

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
