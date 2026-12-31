public protocol NoteEditing: AnyObject {
    var noteText: String { get }
    var isNoteRefused: Bool { get }
    func changeNote(to text: String)
    func closeNote()
}
