import Foundation

public protocol WallClock: Sendable {
    var now: Date { get }
}
