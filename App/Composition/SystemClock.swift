import CoreDomain
import Foundation

struct SystemClock: WallClock {
    var now: Date {
        Date()
    }
}
