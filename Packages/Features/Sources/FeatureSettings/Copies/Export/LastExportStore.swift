import Foundation

// A file of its own, and not a row of the ledger: a copy never carries it and a Restore does not change it.
public struct LastExportStore {
    private let file: URL

    public init(file: URL) {
        self.file = file
    }

    func load() -> Date? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(Date.self, from: data)
    }

    // A failure is not said: the copy itself was saved.
    func keep(_ savedAt: Date) {
        try? JSONEncoder().encode(savedAt).write(to: file, options: .atomic)
    }
}
