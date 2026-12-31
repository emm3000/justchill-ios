import CoreDomain
import CoreUI
import SwiftUI

/// One Account of the list, and how many Movements it has. A tap opens its form.
struct AccountRow: View {
    let counted: CountedAccount
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            CountedRow(
                symbolName: AccountLook.symbolName(of: counted.account.type), color: .secondary,
                name: counted.account.name, movements: counted.movements)
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: "Cambiar \(counted.account.name)"))
    }
}

#if DEBUG
private struct AccountRowSamples: View {
    var body: some View {
        List {
            AccountRow(counted: CountedAccount(account: PreviewAccounts.yape, movements: 1_399)) {}
            AccountRow(counted: CountedAccount(account: PreviewAccounts.longName, movements: 0)) {}
        }
    }
}

#Preview("Usual text") {
    AccountRowSamples()
}

#Preview("Largest text") {
    AccountRowSamples()
        .dynamicTypeSize(.accessibility5)
}
#endif
