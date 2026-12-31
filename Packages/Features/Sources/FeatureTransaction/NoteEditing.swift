/// A model whose Movement has a note that `NoteSheet` edits.
protocol NoteEditing: AnyObject {
    var noteText: String { get }
    /// The last text did not fit, and what there was stayed.
    var isNoteRefused: Bool { get }
    func changeNote(to text: String)
    func closeNote()
}
