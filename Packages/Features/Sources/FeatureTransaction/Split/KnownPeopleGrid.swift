import CoreDomain
import CoreUI
import SwiftUI

struct KnownPeopleGrid: View {
    let people: [SplitContents.KnownPerson]
    let onTap: (Person) -> Void

    @ScaledMetric(relativeTo: .subheadline) private var smallestWidth: CGFloat = 96

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: smallestWidth), spacing: 8)], spacing: 8) {
            ForEach(people, id: \.person.key) { known in
                Button {
                    onTap(known.person)
                } label: {
                    GridFace(known.person.name, isPicked: known.isIn)
                }
                .accessibilityAddTraits(known.isIn ? .isSelected : [])
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: "Gente que ya conoces"))
    }
}
