import CoreDomain

extension Amount {
    private static let shortestVisibleBar = 0.03

    func barLength(outOf longest: Amount) -> Double {
        self > .zero ? max(fraction(of: longest), Self.shortestVisibleBar) : 0
    }

    // `whole` has to be above zero.
    func fraction(of whole: Amount) -> Double {
        Double(cents) / Double(whole.cents)
    }
}
