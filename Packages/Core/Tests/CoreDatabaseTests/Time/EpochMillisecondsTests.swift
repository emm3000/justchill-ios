import Foundation
import Testing

@testable import CoreDatabase

struct EpochMillisecondsTests {
    /// Rounded down, the second one would be stored 1 ms earlier: a `Date` keeps it a hair below.
    @Test(
        "an instant is stored with the milliseconds it had",
        arguments: [1_797_388_859_999, 2_147_483_834_134] as [Int64])
    func keepsMilliseconds(epochMilliseconds: Int64) {
        #expect(Date(epochMilliseconds: epochMilliseconds).epochMilliseconds == epochMilliseconds)
    }
}
