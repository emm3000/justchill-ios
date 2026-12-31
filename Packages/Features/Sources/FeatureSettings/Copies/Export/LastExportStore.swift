import Foundation

/// Keeps when the last full copy was saved, in a file of its own: it is not part of the ledger, so it never travels
/// in a copy and a Restore does not change it. `docs/product/copies.md`, "What the person sees".
public struct LastExportStore {
    private let file: URL

    public init(file: URL) {
        self.file = file
    }

    /// Nil when none was saved, or when the file cannot be read.
    func load() -> Date? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(Date.self, from: data)
    }

    /// A failure is not said: the copy itself was saved.
    func keep(_ savedAt: Date) {
        try? JSONEncoder().encode(savedAt).write(to: file, options: .atomic)
    }
}
