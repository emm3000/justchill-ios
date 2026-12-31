import CoreUI
import SwiftUI

/// The Account, the day and the note a tap would save with. Each one opens its choice.
struct PadDetails: View {
    /// Nil when there is no Account.
    let accountName: String?
    let dayText: String
    let note: String
    let onAccount: () -> Void
    let onDay: () -> Void
    let onNote: () -> Void

    var body: some View {
        PadDetailsRow(details: [account, day, noteDetail].compactMap(\.self))
    }

    var spokenDay: String {
        day.spokenText
    }

    var spokenNote: String {
        noteDetail.spokenText
    }

    private var account: PadDetail? {
        accountName.map { name in
            PadDetail(
                text: name,
                symbolName: "creditcard",
                spokenText: "Con qué: \(name)",
                hint: "Cambiar con qué",
                onTap: onAccount
            )
        }
    }

    private var day: PadDetail {
        .day(dayText, onTap: onDay)
    }

    private var noteDetail: PadDetail {
        .note(note, onTap: onNote)
    }
}

#if DEBUG
#Preview("Untouched") {
    PadDetails(accountName: "Efectivo", dayText: "Hoy", note: "", onAccount: {}, onDay: {}, onNote: {})
        .padding()
}

#Preview("Changed, largest text") {
    PadDetails(
        accountName: "BCP", dayText: "25 dic", note: "Menú con Ana", onAccount: {}, onDay: {}, onNote: {}
    )
    .padding()
    .dynamicTypeSize(.accessibility5)
}
#endif
