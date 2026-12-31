import CoreDomain
import CoreUI
import SwiftUI

/// "En qué se fue": the Categories of the Month, the largest first. Its words are in `CategorySpending+RowText.swift`.
struct CategoriesSection: View {
    let categories: [CategorySpending]
    let onOpen: (CoreDomain.Category?) -> Void

    var body: some View {
        Section {
            ForEach(categories, id: \.category?.id, content: row)
        } header: {
            SectionHeader(title: "En qué se fue")
        }
    }

    private func row(of spending: CategorySpending) -> some View {
        let look = CategoryLook(of: spending.category)
        // They come with the largest first.
        let largest = categories.first?.spend ?? spending.spend
        return Button {
            onOpen(spending.category)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                IconRow(symbolName: look.symbolName, color: look.color) {
                    TitledAmountRow(title: spending.name, line: spending.share, money: MoneyText(spending.spend))
                }
                ProportionBar(length: spending.spend.barLength(outOf: largest), color: look.color)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spending.spokenRow))
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: "Ver sus gastos"))
    }
}
