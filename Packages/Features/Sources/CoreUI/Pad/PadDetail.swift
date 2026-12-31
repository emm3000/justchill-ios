import SwiftUI

public struct PadDetail: Identifiable {
    public let text: String
    public let symbolName: String
    public let spokenText: String
    public let hint: String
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

    public static func day(_ shortDayText: String, onTap: @escaping () -> Void) -> PadDetail {
        PadDetail(
            text: shortDayText,
            symbolName: "calendar",
            spokenText: "Cuándo: \(shortDayText.lowercased())",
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
