import SwiftUI

/// The title of a section, with a few words beside it when it has them. VoiceOver reads both as one heading.
public struct SectionHeader: View {
    private let title: String
    private let detail: String?

    public init(title: String, detail: String? = nil) {
        self.title = title
        self.detail = detail
    }

    /// With large text the detail goes below.
    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: title)
                Spacer()
                detailText
            }
            VStack(alignment: .leading) {
                Text(verbatim: title)
                detailText
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var detailText: some View {
        if let detail {
            Text(verbatim: detail)
        }
    }
}
