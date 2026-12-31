import CoreDomain
import CoreUI
import SwiftUI

/// One list of people in Deudas. With nobody in it there is no title either.
struct PeopleSection: View {
    let title: String
    /// "2 personas". "Al día" has none.
    var count: String?
    let people: [PersonLoans]
    let today: Day
    let onOpen: (Person, LoanDirection) -> Void

    var body: some View {
        if !people.isEmpty {
            Section {
                ForEach(people, id: \.person.key, content: row)
            } header: {
                header
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
            }
        }
    }

    /// With large text the count goes below.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: title)
                Spacer()
                countText
            }
            VStack(alignment: .leading) {
                Text(verbatim: title)
                countText
            }
        }
    }

    @ViewBuilder
    private var countText: some View {
        if let count {
            Text(verbatim: count)
        }
    }

    private func row(of loans: PersonLoans) -> some View {
        Button {
            onOpen(loans.person, loans.direction)
        } label: {
            TitledAmountRow(title: loans.person.name, line: loans.dateLine(today: today), money: loans.rowMoney)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: loans.spokenRow(today: today)))
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: loans.direction.seeDebts))
    }
}
