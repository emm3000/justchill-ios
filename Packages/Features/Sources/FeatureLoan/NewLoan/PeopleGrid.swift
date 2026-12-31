import CoreDomain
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
                    GridFace(text: person.name)
                }
                .accessibilityLabel(Text(verbatim: person.spokenName(saving: amount, direction)))
            }
            Button(action: onOther) {
                GridFace(text: "Otra persona", symbolName: "plus")
            }
        }
        .buttonStyle(.plain)
    }
}

private struct GridFace: View {
    let text: String
    var symbolName: String?

    var body: some View {
        HStack(spacing: 4) {
            if let symbolName {
                Image(systemName: symbolName)
                    .foregroundStyle(.secondary)
            }
            Text(verbatim: text)
                .multilineTextAlignment(.center)
        }
        .font(.subheadline)
        .padding(8)
        // As tall as the tallest of its row, which has the longest name.
        .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
        .contentShape(.rect)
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
