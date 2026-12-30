import CoreDomain
import CoreUI
import SwiftUI

struct MonthDaySection: View {
    let title: String
    let movements: [Movement]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            Text(verbatim: title)
                .font(Typography.caption)
                .foregroundStyle(Palette.textSecondary)
                .padding(.horizontal, Spacing.s4)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                ForEach(movements, id: \.id) { (movement: Movement) in
                    FlatRow(Self.rowTitle(of: movement), amount: Self.rowMoney(of: movement))
                }
            }
        }
    }

    private static func rowTitle(of movement: Movement) -> String {
        movement.description.isEmpty ? "Sin categoría" : movement.description
    }

    private static func rowMoney(of movement: Movement) -> MoneyText {
        MoneyText(movement.amount, sign: movement.type == .income ? .positive : .unsigned)
    }
}
