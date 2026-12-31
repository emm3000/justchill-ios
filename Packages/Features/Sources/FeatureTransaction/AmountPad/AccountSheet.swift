import CoreDomain
import SwiftUI

/// Every Account, to choose where the Movement goes. Picking one closes it.
struct AccountSheet: View {
    let type: MovementType
    let accounts: [Account]
    let pickedID: AccountID?
    let onPick: (AccountID) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                // The navigation bar would cut the question short.
                Section {
                    ForEach(accounts, id: \.id, content: row)
                } header: {
                    Text(verbatim: type.accountQuestion)
                        .font(.headline)
                        .foregroundStyle(Color.primary)
                        .textCase(nil)
                }
            }
            // The system's blue is not one of the app's colours.
            .tint(.primary)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar", systemImage: "xmark", role: .close) { dismiss() }
                }
            }
        }
    }

    private func row(_ account: Account) -> some View {
        Button {
            onPick(account.id)
            dismiss()
        } label: {
            HStack {
                Text(verbatim: account.name)
                    .foregroundStyle(.primary)
                Spacer()
                if account.id == pickedID {
                    Image(systemName: "checkmark")
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityAddTraits(account.id == pickedID ? .isSelected : [])
    }
}

#if DEBUG
private struct AccountPreview: View {
    var type = MovementType.spend
    var names = ["Efectivo", "Yape", "BCP"]

    var body: some View {
        AccountSheet(
            type: type,
            accounts: names.map { Account(id: AccountID($0), name: $0, type: .cash) },
            pickedID: AccountID("Efectivo"),
            onPick: { _ in }
        )
    }
}

#Preview("Spend") {
    AccountPreview()
}

#Preview("Income") {
    AccountPreview(type: .income)
}

#Preview("Largest text") {
    AccountPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
