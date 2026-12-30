import CoreDomain
import Foundation

public struct FixedClock: CoreDomain.Clock {
    public let now: Date

    public init(now: Date) {
        self.now = now
    }

    public init(_ iso8601: String) throws {
        guard let instant: Date = ISO8601DateFormatter().date(from: iso8601) else {
            throw FixtureError.unreadableInstant(iso8601)
        }
        now = instant
    }
}

public enum FixtureError: Error {
    case unreadableInstant(String)
    case unknownZone(String)
}

extension TimeZone {
    public static func fixture(_ identifier: String) throws -> TimeZone {
        guard let zone: TimeZone = TimeZone(identifier: identifier) else { throw FixtureError.unknownZone(identifier) }
        return zone
    }
}
