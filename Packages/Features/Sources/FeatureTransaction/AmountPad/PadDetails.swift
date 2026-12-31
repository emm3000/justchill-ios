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
        PadDetailsRow(details: [account, day, noteDetail])
    }

    var spokenAccount: String {
        account.spokenText
    }

    var spokenDay: String {
        day.spokenText
    }

    var spokenNote: String {
        noteDetail.spokenText
    }

    private var account: PadDetail {
        PadDetail(
            text: accountName ?? "Crear cuenta",
            symbolName: "creditcard",
            spokenText: accountName.map { "Con qué: \($0)" } ?? "Crear cuenta",
            hint: accountName == nil ? "" : "Cambiar con qué",
            onTap: onAccount
        )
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

#Preview("No Account") {
    PadDetails(accountName: nil, dayText: "Hoy", note: "", onAccount: {}, onDay: {}, onNote: {})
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
