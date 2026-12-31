import CoreDomain
import CoreUI
import SwiftUI

/// Every Account, to choose where the Movement goes. Picking one closes it. `additions` are the ways to add another.
struct AccountSheet<Additions: View>: View {
    let type: MovementType
    let accounts: [Account]
    let pickedID: AccountID?
    let onPick: (AccountID) -> Void
    @ViewBuilder let additions: Additions

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(accounts, id: \.id, content: row)
                } header: {
                    QuestionHeader(question: type.accountQuestion)
                }
                additions
            }
            .neutralTint()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }

    private func row(_ account: Account) -> some View {
        ChoiceRow(account.name, isPicked: account.id == pickedID) {
            onPick(account.id)
            dismiss()
        }
    }
}

#if DEBUG
private struct AccountPreview: View {
    var type = MovementType.spend
    var names = ["Efectivo", "Yape", "BCP"]
    /// As on the pad.
    var offersSuggestions = true
    var hasAddFailed = false

    var body: some View {
        AccountSheet(
            type: type,
            accounts: names.map { Account(id: AccountID($0), name: $0, type: .cash) },
            pickedID: AccountID("Efectivo"),
            onPick: { _ in },
            additions: {
                if offersSuggestions {
                    SuggestionsSection(
                        suggestions: [Account]().missingSuggestions.map {
                            AccountSuggestion(account: $0, isTapped: false)
                        },
                        hasAddFailed: hasAddFailed,
                        onAdd: { _ in },
                        onAddOther: {}
                    )
                } else {
                    Button("Agregar otra cuenta") {}
                }
            }
        )
    }
}

#Preview("Spend") {
    AccountPreview()
}

#Preview("Income") {
    AccountPreview(type: .income)
}

#Preview("Not added") {
    AccountPreview(hasAddFailed: true)
}

#Preview("No Account") {
    AccountPreview(names: [])
}

#Preview("On the page of a Movement") {
    AccountPreview(offersSuggestions: false)
}

#Preview("Largest text") {
    AccountPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
