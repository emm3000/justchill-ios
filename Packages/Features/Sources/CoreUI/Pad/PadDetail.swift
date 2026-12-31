import SwiftUI

/// Something a pad saves with besides the Amount, such as its day. A tap opens its choice.
public struct PadDetail: Identifiable {
    public let text: String
    let symbolName: String
    /// What VoiceOver says: the question and its answer, or how to add one.
    public let spokenText: String
    /// What the tap does. Empty when `spokenText` already says it.
    public let hint: String
    /// Its text has no short form, so it takes the width that the others leave.
    let isLong: Bool
    let onTap: () -> Void

    public var id: String { symbolName }

    public init(
        text: String,
        symbolName: String,
        spokenText: String,
        hint: String,
        isLong: Bool = false,
        onTap: @escaping () -> Void
    ) {
        self.text = text
        self.symbolName = symbolName
        self.spokenText = spokenText
        self.hint = hint
        self.isLong = isLong
        self.onTap = onTap
    }

    /// `text` is "Hoy", "Ayer" or "25 dic".
    public static func day(_ text: String, onTap: @escaping () -> Void) -> PadDetail {
        PadDetail(
            text: text,
            symbolName: "calendar",
            spokenText: "Cuándo: \(text.lowercased())",
            hint: "Cambiar el día",
            onTap: onTap
        )
    }

    public static func note(_ note: String, onTap: @escaping () -> Void) -> PadDetail {
        PadDetail(
            text: note.isEmpty ? "Nota" : note,
            symbolName: "note.text",
            spokenText: note.isEmpty ? "Agregar una nota" : "Nota: \(note)",
            hint: note.isEmpty ? "" : "Cambiar la nota",
            isLong: true,
            onTap: onTap
        )
    }
}
