import CoreDomain

extension Amount {
    /// Under it a bar could not be seen.
    private static let shortestBar = 0.03

    /// From 0, which is no bar, to 1, which is the whole length.
    func barLength(outOf longest: Amount) -> Double {
        self > .zero ? max(fraction(of: longest), Self.shortestBar) : 0
    }

    /// `whole` is above zero.
    func fraction(of whole: Amount) -> Double {
        Double(cents) / Double(whole.cents)
    }
}
