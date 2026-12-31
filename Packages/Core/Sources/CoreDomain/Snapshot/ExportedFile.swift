import Foundation

/// A file made and not placed yet: the person chooses where it goes, and can change its name.
public struct ExportedFile: Equatable, Sendable {
    public let name: String
    public let bytes: Data

    public init(name: String, bytes: Data) {
        self.name = name
        self.bytes = bytes
    }
}
