import CoreDomain
import CoreUI
import SwiftUI

struct PadDetails: View {
    let account: Account?
    let dayText: String
    let note: String
    let onAccount: () -> Void
    let onDay: () -> Void
    let onNote: () -> Void

    var body: some View {
        PadDetailsRow(details: [accountDetail, day, noteDetail])
    }

    var spokenAccount: String {
        accountDetail.spokenText
    }

    var spokenDay: String {
        day.spokenText
    }

    var spokenNote: String {
        noteDetail.spokenText
    }

    var accountDetail: PadDetail {
        PadDetail(
            id: "account",
            text: account?.name ?? "Crear cuenta",
            symbolName: account.map { AccountLook.symbolName(of: $0.type) } ?? "creditcard",
            spokenText: account.map { "Con qué: \($0.name)" } ?? "Crear cuenta",
            hint: account == nil ? "" : "Cambiar con qué",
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
private let previewCash = Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
private let previewBank = Account(id: AccountID("bank"), name: "BCP", type: .bank)

#Preview("Untouched") {
    PadDetails(account: previewCash, dayText: "Hoy", note: "", onAccount: {}, onDay: {}, onNote: {})
        .padding()
}

#Preview("No Account") {
    PadDetails(account: nil, dayText: "Hoy", note: "", onAccount: {}, onDay: {}, onNote: {})
        .padding()
}

#Preview("Changed, largest text") {
    PadDetails(
        account: previewBank, dayText: "25 dic", note: "Menú con Ana", onAccount: {}, onDay: {}, onNote: {}
    )
    .padding()
    .dynamicTypeSize(.accessibility5)
}
#endif
