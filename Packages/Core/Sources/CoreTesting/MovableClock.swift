import CoreDomain
import Foundation
import Synchronization

public final class MovableClock: WallClock {
    private let instant: Mutex<Date>

    public init(_ iso8601: String) throws {
        instant = Mutex(try FixedClock(iso8601).now)
    }

    public var now: Date {
        instant.withLock { $0 }
    }

    public func move(to iso8601: String) throws {
        let moved = try FixedClock(iso8601).now
        instant.withLock { $0 = moved }
    }
}
