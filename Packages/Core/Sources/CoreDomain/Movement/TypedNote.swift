public struct TypedNote: Hashable, Sendable {
    public private(set) var text: String
    public private(set) var isRefused = false

    public init(_ text: String = "") {
        self.text = text
    }

    public var note: Note {
        Note(text) ?? .none
    }

    public mutating func change(to changed: String) {
        guard changed != text else { return }
        isRefused = Note(changed) == nil
        guard !isRefused else { return }
        text = changed
    }

    public mutating func close() {
        text = note.text
        isRefused = false
    }
}
