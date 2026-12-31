import CoreDomain
import CoreUI
import SwiftUI

/// The known people, and "Otra persona" for anybody else. A tap on a Person saves.
struct PeopleGrid: View {
    let people: [Person]
    let amount: Amount
    let direction: LoanDirection
    let onTap: (Person) -> Void
    let onOther: () -> Void

    /// Three to a row at the usual text size, and fewer as the text grows.
    @ScaledMetric(relativeTo: .subheadline) private var smallestWidth: CGFloat = 104

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: smallestWidth), spacing: 8)], spacing: 8) {
            ForEach(people, id: \.key) { person in
                Button {
                    onTap(person)
                } label: {
                    GridFace(person.name)
                }
                .accessibilityLabel(Text(verbatim: person.spokenName(saving: amount, direction)))
            }
            Button(action: onOther) {
                GridFace("Otra persona", symbolName: "plus")
            }
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
private struct PeopleGridSample: View {
    var names = ["Ana Torres", "Luis", PreviewLoans.veryLongName, "Rosa"]

    var body: some View {
        PeopleGrid(
            people: names.map { Person(name: $0, key: PersonKey($0)) },
            amount: .zero,
            direction: .lent,
            onTap: { _ in },
            onOther: {}
        )
        .padding()
    }
}

#Preview("Usual text") {
    PeopleGridSample()
}

#Preview("Nobody") {
    PeopleGridSample(names: [])
}

#Preview("Largest text") {
    ScrollView { PeopleGridSample() }
        .dynamicTypeSize(.accessibility5)
}
#endif
