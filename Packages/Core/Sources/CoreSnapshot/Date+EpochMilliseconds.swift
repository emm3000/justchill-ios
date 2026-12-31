import Foundation

extension Date {
    private static let millisecondsPerSecond: Double = 1_000

    init(epochMilliseconds: Int64) {
        self.init(timeIntervalSince1970: Double(epochMilliseconds) / Date.millisecondsPerSecond)
    }

    var epochMilliseconds: Int64 {
        Int64((timeIntervalSince1970 * Date.millisecondsPerSecond).rounded(.down))
    }
}
