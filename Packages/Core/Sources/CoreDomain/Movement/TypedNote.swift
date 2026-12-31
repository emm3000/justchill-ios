/// The field where the note of a pad is typed. Text that does not fit is refused whole.
public struct TypedNote: Hashable, Sendable {
    /// The spaces at its ends stay until it is closed.
    public private(set) var text: String
    /// The last text did not fit, and what there was stayed.
    public private(set) var isRefused = false

    public init(_ text: String = "") {
        self.text = text
    }

    public var note: Note {
        Note(text) ?? .none
    }

    public mutating func change(to changed: String) {
        // A refused field is put back to the old text, and the refusal has to outlive that.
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
