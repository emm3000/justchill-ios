import CoreDomain
import CoreUI
import SwiftUI

struct AccountsSection: View {
    let accounts: [AccountSpending]

    var body: some View {
        Section {
            ForEach(accounts, id: \.account.id) { spending in
                IconRow(symbolName: spending.symbolName, color: .secondary) {
                    TitledAmountRow(
                        title: spending.account.name, line: spending.count, money: MoneyText(spending.spend))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spending.spokenRow))
            }
        } header: {
            SectionHeader(title: "Con qué pagaste")
        }
    }
}
