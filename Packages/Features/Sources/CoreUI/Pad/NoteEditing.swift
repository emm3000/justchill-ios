/// A model with a note that `NoteSheet` edits.
public protocol NoteEditing: AnyObject {
    var noteText: String { get }
    /// The last text did not fit, and what there was stayed.
    var isNoteRefused: Bool { get }
    func changeNote(to text: String)
    func closeNote()
}
