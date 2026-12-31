import Foundation

/// A file that goes away with the test.
final class TemporaryFile: Sendable {
    let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    init(_ bytes: Data) throws {
        try bytes.write(to: url)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }
}
