import Foundation

/// Says what time it is, so that a test can choose the answer.
public protocol WallClock: Sendable {
    var now: Date { get }
}
